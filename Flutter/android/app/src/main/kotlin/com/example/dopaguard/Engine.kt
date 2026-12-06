package com.example.dopaguard

import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.os.Build
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import java.util.UUID

/**
 * The phone side of file 01 / 04: collects usage, builds sessions with their 9 features,
 * detects the wake time, keeps the daily counters. Runs every minute from [TrackerService].
 */
object Engine {
    // file 04 §12
    private const val MERGE_GAP_MS = 30_000L
    private const val MIN_SESSION_MS = 10_000L
    private const val WAKE_GAP_MS = 4 * 3_600_000L
    private const val SHORT_CHECK_MS = 2 * 60_000L
    private const val SHORT_QUIET_MS = 30 * 60_000L
    private const val ACTIVE_WINDOW_MS = 30 * 60_000L
    private const val ACTIVE_UNLOCKS = 3
    private const val ACTIVE_SCREEN_MS = 5 * 60_000L
    private const val WAKE_UNCERTAIN_DIFF_MS = 90 * 60_000L

    private val IGNORED = setOf("com.android.systemui", BuildConfig.APPLICATION_ID)

    private val dayFmt = SimpleDateFormat("yyyy-MM-dd", Locale.US)
    private val isoFmt = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ssXXX", Locale.US)

    fun dayKey(ts: Long): String = dayFmt.format(Date(ts))
    fun iso(ts: Long): String = isoFmt.format(Date(ts))
    fun hhmm(ts: Long): String = SimpleDateFormat("HH:mm", Locale.US).format(Date(ts))

    private fun at(ts: Long, hour: Int, minute: Int = 0, dayOffset: Int = 0): Long = Calendar.getInstance().run {
        timeInMillis = ts
        add(Calendar.DAY_OF_YEAR, dayOffset)
        set(Calendar.HOUR_OF_DAY, hour); set(Calendar.MINUTE, minute); set(Calendar.SECOND, 0); set(Calendar.MILLISECOND, 0)
        timeInMillis
    }

    // --- 1. collect ----------------------------------------------------------------------------

    @Synchronized
    fun pollUsage(ctx: Context) {
        val store = Store.get(ctx)
        val now = System.currentTimeMillis()
        val from = store.long("last_poll").takeIf { it > 0 } ?: (now - 3_600_000)
        val usm = ctx.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val events = usm.queryEvents(from, now)
        val e = UsageEvents.Event()
        while (events.hasNextEvent()) {
            events.getNextEvent(e)
            val kind = when (e.eventType) {
                UsageEvents.Event.ACTIVITY_RESUMED -> "FOREGROUND"
                UsageEvents.Event.ACTIVITY_PAUSED -> "BACKGROUND"
                15 -> "SCREEN_ON"   // SCREEN_INTERACTIVE (API 28)
                16 -> "SCREEN_OFF"  // SCREEN_NON_INTERACTIVE
                18 -> "UNLOCK"      // KEYGUARD_HIDDEN
                else -> null
            } ?: continue
            store.addRaw(e.timeStamp, kind, e.packageName ?: "")
        }
        store.setLong("last_poll", now)
    }

    // --- 2. sessions ------------------------------------------------------------------------------

    data class Sess(val pkg: String, val start: Long, var end: Long, var open: Boolean) {
        val duration get() = end - start
    }

    /** Foreground sessions from raw events (merge gap 30 s, drop < 10 s). */
    fun sessions(raw: List<Store.Raw>, now: Long): List<Sess> {
        val out = ArrayList<Sess>()
        var cur: Sess? = null
        fun close(ts: Long) {
            cur?.let { it.end = maxOf(it.start, ts); it.open = false; out.add(it) }
            cur = null
        }
        for (r in raw) {
            when (r.kind) {
                "FOREGROUND" -> {
                    if (r.pkg in IGNORED) {
                        // Our own app / system UI on top: the app before it is no longer in use.
                        if (r.pkg == BuildConfig.APPLICATION_ID) close(r.ts)
                        continue
                    }
                    val c = cur
                    if (c != null && c.pkg == r.pkg) continue
                    close(r.ts)
                    val last = out.lastOrNull()
                    if (last != null && last.pkg == r.pkg && r.ts - last.end <= MERGE_GAP_MS) {
                        out.removeAt(out.size - 1)
                        cur = last.also { it.open = true }
                    } else {
                        cur = Sess(r.pkg, r.ts, r.ts, true)
                    }
                }
                "BACKGROUND" -> if (cur?.pkg == r.pkg) close(r.ts)
                "SCREEN_OFF" -> close(r.ts)
            }
        }
        cur?.let { it.end = now; out.add(it) }
        return out.filter { it.open || it.duration >= MIN_SESSION_MS }
    }

    // --- 3. wake detection (file 04 §6) ---------------------------------------------------------------

    data class Wake(val ts: Long, val sleep: Long?, val uncertain: Boolean)

    fun detectWake(raw: List<Store.Raw>, now: Long, recentWakes: List<Long>): Wake? {
        val unlocks = raw.filter { it.kind == "UNLOCK" || it.kind == "USER_PRESENT" }.map { it.ts }.distinct().sorted()
        val offs = raw.filter { it.kind == "SCREEN_OFF" }.map { it.ts }.sorted()
        if (unlocks.isEmpty()) return null
        fun screenAfter(u: Long): Long = (offs.firstOrNull { it > u } ?: now) - u
        // Short night checks (< 2 min, then ≥ 30 min quiet) don't break the gap.
        val real = unlocks.filterIndexed { i, u ->
            val next = unlocks.getOrNull(i + 1) ?: Long.MAX_VALUE
            !(screenAfter(u) < SHORT_CHECK_MS && next - u >= SHORT_QUIET_MS)
        }
        if (real.isEmpty()) return null
        val windowStart = at(now, 20, 0, -1)
        val noon = at(now, 12)
        var best: Pair<Long, Long>? = null // (gap start, gap end)
        for (i in 1 until real.size) {
            val gapStart = real[i - 1] + screenAfter(real[i - 1])
            val gapEnd = real[i]
            if (gapStart < windowStart || gapStart > noon) continue
            if (gapEnd - gapStart >= WAKE_GAP_MS && (best == null || gapEnd - gapStart > best.second - best.first)) best = gapStart to gapEnd
        }
        val afterGap = real.filter { it >= (best?.second ?: at(now, 4)) }
        for (u in afterGap) {
            val within = unlocks.count { it in u..(u + ACTIVE_WINDOW_MS) }
            var screen = 0L
            for (x in unlocks.filter { it in u..(u + ACTIVE_WINDOW_MS) }) screen += minOf(screenAfter(x), ACTIVE_WINDOW_MS)
            val active = within >= ACTIVE_UNLOCKS || screen >= ACTIVE_SCREEN_MS
            if (active) {
                val shortChecks = best?.let { (s, e) -> unlocks.count { it in s..e } - real.count { it in s..e } } ?: 0
                val avg = recentWakes.takeLast(3).map { (it - at(it, 0)) }.average()
                val diff = if (recentWakes.isEmpty()) 0.0 else kotlin.math.abs((u - at(u, 0)) - avg)
                val uncertain = best == null || shortChecks >= 2 || diff > WAKE_UNCERTAIN_DIFF_MS
                return Wake(u, best?.first, uncertain)
            }
            if (now - u < ACTIVE_WINDOW_MS) return null // wait until we know
        }
        return null
    }

    /** Wake time of [day] (yyyy-MM-dd) or 0. */
    fun wakeOf(store: Store, day: String): Long = store.long("wake_$day")

    fun setWake(store: Store, day: String, ts: Long, source: String, sleep: Long? = null) {
        store.setLong("wake_$day", ts)
        store.setStr("wake_src_$day", source)
        sleep?.let { store.setLong("sleep_$day", it) }
    }

    /** The current day = the date of the latest wake (or yesterday until today's wake is found). */
    fun currentDay(store: Store, now: Long): Pair<String, Long> {
        val today = dayKey(now)
        val w = wakeOf(store, today)
        if (w in 1..now) return today to w
        val yest = dayKey(now - 86_400_000)
        val wy = wakeOf(store, yest)
        return if (wy > 0 && now - wy < 30 * 3_600_000L) yest to wy else today to at(now, 0)
    }

    fun dayOf(store: Store, ts: Long): String {
        val d = dayKey(ts)
        val w = wakeOf(store, d)
        return if (w > 0 && ts < w) dayKey(ts - 86_400_000) else d
    }

    private fun updateWake(ctx: Context, store: Store, now: Long) {
        val today = dayKey(now)
        if (wakeOf(store, today) > 0) return
        store.wakeFixed?.let { fixed ->
            val (h, m) = fixed.split(":").map { it.toInt() }
            val ts = at(now, h, m)
            if (now >= ts) setWake(store, today, ts, "manual")
            return
        }
        if (now < at(now, 4)) return
        val raw = store.raw(at(now, 18, 0, -1), now)
        val recent = (1..3).mapNotNull { wakeOf(store, dayKey(now - it * 86_400_000L)).takeIf { w -> w > 0 } }
        val w = detectWake(raw, now, recent)
        when {
            w != null -> {
                setWake(store, today, w.ts, "detected", w.sleep)
                if (w.uncertain) Notifier.wakeCheck(ctx, today, w.ts)
                Notifier.morningPlan(ctx, store, today)
            }
            now >= at(now, 14) -> {
                // No clear wake by 14:00 → first unlock after 04:00, and ask.
                val first = raw.firstOrNull { (it.kind == "UNLOCK" || it.kind == "USER_PRESENT") && it.ts >= at(now, 4) }?.ts ?: at(now, 8)
                setWake(store, today, first, "detected")
                Notifier.wakeCheck(ctx, today, first)
            }
        }
    }

    // --- 4. features + queue -------------------------------------------------------------------------

    private val gameCache = HashMap<String, Boolean>()

    fun isGame(ctx: Context, pkg: String): Boolean = gameCache.getOrPut(pkg) {
        try {
            val ai = ctx.packageManager.getApplicationInfo(pkg, 0)
            @Suppress("DEPRECATION")
            ai.category == ApplicationInfo.CATEGORY_GAME || (ai.flags and ApplicationInfo.FLAG_IS_GAME) != 0
        } catch (_: PackageManager.NameNotFoundException) {
            false
        }
    }

    /** Limited apps right now: the plan's locked list, or the user's list before the first plan. */
    fun limited(store: Store): Set<String> {
        val plan = store.plan
        val fromPlan = plan?.optJSONArray("locked_packages")?.let { a -> (0 until a.length()).map { a.getString(it) }.toSet() }
        return fromPlan ?: store.tracked
    }

    private fun sessionJson(ctx: Context, store: Store, s: Sess, all: List<Sess>, raw: List<Store.Raw>, limited: Set<String>): JSONObject {
        val unlocks = raw.filter { it.kind == "UNLOCK" || it.kind == "USER_PRESENT" }.map { it.ts }
        val switches = all.count { it.start in (s.start - 15 * 60_000) until s.start }
        val winStart = s.end - 60 * 60_000
        var total = 0L
        var fast = 0L
        for (o in all) {
            val ov = minOf(o.end, s.end) - maxOf(o.start, winStart)
            if (ov > 0) {
                total += ov
                if (o.pkg in limited) fast += ov
            }
        }
        val day = dayOf(store, s.start)
        val wake = wakeOf(store, day)
        val scrolls = store.scrolls(s.pkg, s.start, s.end)
        val minutes = s.duration / 60_000.0
        val cal = Calendar.getInstance().apply { timeInMillis = s.start }
        val hour = cal.get(Calendar.HOUR_OF_DAY)
        val notif = store.notifsSince(s.start - 15_000).any { it.second == s.pkg && it.first <= s.start }
        return JSONObject().apply {
            put("session_id", UUID.nameUUIDFromBytes("${store.deviceId}|${s.pkg}|${s.start}".toByteArray()).toString())
            put("package", s.pkg)
            put("is_fast_app", s.pkg in limited)
            put("is_game", isGame(ctx, s.pkg))
            put("start_ts", iso(s.start))
            put("end_ts", iso(s.end))
            put("duration_sec", (s.duration / 1000).toInt())
            put("scroll_count", scrolls)
            put("scroll_per_min", if (minutes > 0) Math.round(scrolls / minutes * 10) / 10.0 else 0.0)
            put("app_switches_15min", switches)
            put("fast_ratio_60min", if (total > 0) Math.round(fast * 100.0 / total) / 100.0 else 0.0)
            put("unlocks_60min", unlocks.count { it in (s.start - 3_600_000) until s.start })
            put("minutes_since_wake", if (wake in 1..s.start) ((s.start - wake) / 60_000).toInt() else JSONObject.NULL)
            put("hour_of_day", hour)
            put("day_of_week", (cal.get(Calendar.DAY_OF_WEEK) + 5) % 7) // Monday = 0
            put("is_night", hour < 5)
            put("opened_from_notification", notif)
            put("app_version", BuildConfig.VERSION_NAME)
        }
    }

    data class DayCounters(val total: Long, val fast: Long, val games: Long, val perApp: Map<String, Long>)

    fun counters(ctx: Context, sessions: List<Sess>, limited: Set<String>): DayCounters {
        var total = 0L; var fast = 0L; var games = 0L
        val per = HashMap<String, Long>()
        for (s in sessions) {
            total += s.duration
            per[s.pkg] = (per[s.pkg] ?: 0) + s.duration
            if (s.pkg in limited) {
                fast += s.duration
                if (isGame(ctx, s.pkg)) games += s.duration
            }
        }
        return DayCounters(total, fast, games, per)
    }

    /** Today's sessions so far (current day, wake to now) — used for live limits. */
    fun today(ctx: Context, now: Long = System.currentTimeMillis()): Pair<String, List<Sess>> {
        val store = Store.get(ctx)
        val (day, start) = currentDay(store, now)
        val raw = store.raw(start - MERGE_GAP_MS, now)
        return day to sessions(raw, now).map { if (it.start < start) it.copy(start = start) else it }
    }

    private fun queueDay(ctx: Context, store: Store, day: String, sessions: List<Sess>, raw: List<Store.Raw>, limited: Set<String>) {
        if (sessions.isEmpty() && wakeOf(store, day) == 0L) return
        val c = counters(ctx, sessions, limited)
        val wake = wakeOf(store, day)
        val nightStart = at(if (wake > 0) wake else sessions.first().start, 0)
        var night = 0L
        for (s in sessions) night += maxOf(0, minOf(s.end, nightStart + 5 * 3_600_000) - maxOf(s.start, nightStart))
        val pickups = raw.count { (it.kind == "UNLOCK" || it.kind == "USER_PRESENT") && dayOf(store, it.ts) == day }
        store.queue("daily_usage", day, JSONObject().apply {
            put("date", day)
            put("wake_ts", if (wake > 0) iso(wake) else JSONObject.NULL)
            put("wake_source", store.str("wake_src_$day") ?: JSONObject.NULL)
            put("sleep_ts", store.long("sleep_$day").takeIf { it > 0 }?.let { iso(it) } ?: JSONObject.NULL)
            put("total_screen_min", (c.total / 60_000).toInt())
            put("fast_content_min", (c.fast / 60_000).toInt())
            put("gaming_min", (c.games / 60_000).toInt())
            put("pickups", pickups)
            put("night_use_min", (night / 60_000).toInt())
            put("bypass_count", store.prefs.getInt("bypass_$day", 0))
            put("limit_reached_at", store.long("limit_reached_$day").takeIf { it > 0 }?.let { iso(it) } ?: JSONObject.NULL)
        })
    }

    // --- 5. the minute tick -------------------------------------------------------------------------------

    @Synchronized
    fun tick(ctx: Context) {
        val store = Store.get(ctx)
        if (store.paused) return
        val now = System.currentTimeMillis()
        pollUsage(ctx)
        updateWake(ctx, store, now)

        val raw = store.raw(now - 26 * 3_600_000L, now)
        val all = sessions(raw, now)
        val limited = limited(store)
        // Closed sessions are queued (same id every minute → upsert, re-sent only if they changed).
        for (s in all) {
            if (s.open || now - s.end < MERGE_GAP_MS) continue
            store.queue("sessions", sessionJsonId(store, s), sessionJson(ctx, store, s, all, raw, limited))
        }
        PhoneSessions.queue(ctx, store, raw, all, limited, now)
        val (day, _) = currentDay(store, now)
        val byDay = all.groupBy { dayOf(store, it.start) }
        for (d in setOf(day, dayKey(now - 86_400_000))) queueDay(ctx, store, d, byDay[d] ?: emptyList(), raw, limited)

        Limits.check(ctx, store, day, byDay[day] ?: emptyList(), now)

        if (now - store.lastSync >= 30 * 60_000) Sync.runAsync(ctx)
        if (now - store.long("last_prune") > 86_400_000) {
            store.prune(now)
            store.setLong("last_prune", now)
        }
    }

    private fun sessionJsonId(store: Store, s: Sess) =
        UUID.nameUUIDFromBytes("${store.deviceId}|${s.pkg}|${s.start}".toByteArray()).toString()

    /** Minutes per app today, for the Dashboard and the survey. */
    fun usageToday(ctx: Context): Map<String, Int> {
        val (_, sessions) = today(ctx)
        return counters(ctx, sessions, limited(Store.get(ctx))).perApp.mapValues { (it.value / 60_000).toInt() }.filterValues { it > 0 }
    }

    @Suppress("unused")
    private fun sdk() = Build.VERSION.SDK_INT
}
