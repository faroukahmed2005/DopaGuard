package com.example.dopaguard

import android.content.Context
import android.content.Intent
import org.json.JSONObject
import java.util.UUID

/**
 * Enforcement on the phone (file 04 §5, §5b, §7, §8): Morning Lock, daily limit, gaming cap,
 * emergency bypass. Works offline from the cached plan.
 */
object Limits {
    private const val BYPASS_UNLOCK_MS = 10 * 60_000L
    private const val GAMING_WARN_MIN = 10
    private const val WARN_AT = 0.8
    private const val SURVEY_HOUR = 21
    private const val SURVEY_MINUTE = 30
    private const val SURVEY_MIN_APP_MIN = 10

    private var lastLaunch = 0L
    private var lastLaunchPkg = ""

    data class Usage(val usedMin: Int, val gamesMin: Int)

    fun usage(ctx: Context, sessions: List<Engine.Sess>, limited: Set<String>): Usage {
        val c = Engine.counters(ctx, sessions, limited)
        return Usage((c.fast / 60_000).toInt(), (c.games / 60_000).toInt())
    }

    /** "morning" / "limit" / "gaming" if [pkg] must be locked now, else null. */
    fun decide(ctx: Context, pkg: String, now: Long = System.currentTimeMillis()): String? {
        val store = Store.get(ctx)
        if (store.paused) return null
        val plan = store.plan ?: return null
        if (plan.optBoolean("is_baseline", true)) return null
        if (pkg !in Engine.limited(store)) return null
        if (store.long("bypass_until_$pkg") > now) return null

        val (day, sessions) = Engine.today(ctx, now)
        val ml = plan.optJSONObject("morning_lock")
        val wake = Engine.wakeOf(store, day)
        if (ml != null && ml.optBoolean("enabled") && wake > 0) {
            val until = wake + ml.optInt("max_hours", 3) * 3_600_000L
            if (now in wake until until && store.tasksToday(day) < ml.optInt("tasks_required", 3)) return "morning"
        }
        val limit = plan.optInt("limit_min", 0)
        if (limit > 0) {
            val u = usage(ctx, sessions, Engine.limited(store))
            if (u.usedMin >= limit) return "limit"
            val cap = plan.optInt("games_cap_min", 0)
            if (plan.optBoolean("gaming_mode") && cap > 0 && Engine.isGame(ctx, pkg) && u.gamesMin >= cap) return "gaming"
        }
        return null
    }

    /** Called when an app comes to the foreground (accessibility) and every minute for the current app. */
    fun onForeground(ctx: Context, pkg: String) {
        val kind = decide(ctx, pkg) ?: return
        val now = System.currentTimeMillis()
        if (pkg == lastLaunchPkg && now - lastLaunch < 3_000) return
        lastLaunch = now
        lastLaunchPkg = pkg
        val reason = when (kind) {
            "morning" -> "morning_lock"
            "gaming" -> "gaming_cap_reached"
            else -> "limit_reached"
        }
        logLock(ctx, pkg, reason, "blocked")
        val route = "/lock?kind=${if (kind == "morning") "morning" else "limit"}&app=$pkg"
        ctx.startActivity(Intent(ctx, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            putExtra(MainActivity.EXTRA_ROUTE, route)
        })
    }

    fun logLock(ctx: Context, pkg: String, reason: String, action: String) {
        val id = UUID.randomUUID().toString()
        Store.get(ctx).queue("lock_events", id, JSONObject().apply {
            put("id", id); put("ts", Engine.iso(System.currentTimeMillis())); put("package", pkg)
            put("reason", reason); put("action", action)
        })
    }

    /** "I need it now" after the 30 s countdown → 10 minutes unlocked. */
    fun bypass(ctx: Context, pkg: String, reason: String) {
        val store = Store.get(ctx)
        val now = System.currentTimeMillis()
        val (day, _) = Engine.currentDay(store, now)
        store.setLong("bypass_until_$pkg", now + BYPASS_UNLOCK_MS)
        store.prefs.edit().putInt("bypass_$day", store.prefs.getInt("bypass_$day", 0) + 1).apply()
        logLock(ctx, pkg, reason, "bypass_used")
        ctx.packageManager.getLaunchIntentForPackage(pkg)?.let {
            it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            ctx.startActivity(it)
        }
    }

    /** Minute tick: warnings, limit reached, evening survey, and re-check the app on screen. */
    fun check(ctx: Context, store: Store, day: String, sessions: List<Engine.Sess>, now: Long) {
        val plan = store.plan
        val limited = Engine.limited(store)
        val limit = plan?.optInt("limit_min", 0) ?: 0
        if (plan != null && !plan.optBoolean("is_baseline", true) && limit > 0) {
            val u = usage(ctx, sessions, limited)
            if (u.usedMin >= WARN_AT * limit && !store.flag("warn80_$day")) {
                store.setFlag("warn80_$day")
                Notifier.limitWarning(ctx, u.usedMin, limit)
            }
            if (u.usedMin >= limit && store.long("limit_reached_$day") == 0L) store.setLong("limit_reached_$day", now)
            val cap = plan.optInt("games_cap_min", 0)
            if (plan.optBoolean("gaming_mode") && cap > 0) {
                val left = minOf(cap - u.gamesMin, limit - u.usedMin)
                if (left in 1..GAMING_WARN_MIN && !store.flag("gamewarn_$day")) {
                    store.setFlag("gamewarn_$day")
                    Notifier.gamingWarning(ctx, left)
                }
            }
        }
        // 21:30 survey, if it wasn't answered on the limit screen and an app was used ≥ 10 min.
        val cal = java.util.Calendar.getInstance()
        val afterEvening = cal.get(java.util.Calendar.HOUR_OF_DAY) * 60 + cal.get(java.util.Calendar.MINUTE) >= SURVEY_HOUR * 60 + SURVEY_MINUTE
        if (afterEvening && !store.flag("survey_done_$day") && !store.flag("survey_notified_$day")) {
            val c = Engine.counters(ctx, sessions, limited)
            if (c.perApp.any { it.key in limited && it.value >= SURVEY_MIN_APP_MIN * 60_000L }) {
                store.setFlag("survey_notified_$day")
                Notifier.survey(ctx)
            }
        }
        // The limit can be reached while the app stays open.
        sessions.lastOrNull { it.open }?.let { onForeground(ctx, it.pkg) }
    }
}
