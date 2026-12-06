package com.example.dopaguard

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.drawable.Icon
import org.json.JSONObject

/** The notifications of file 05 (screens 11b–11e) with the copy of the design. */
object Notifier {
    private const val CHANNEL = "dg_alerts"
    private var nextId = 100

    private fun nm(ctx: Context): NotificationManager {
        val nm = ctx.getSystemService(NotificationManager::class.java)
        if (nm.getNotificationChannel(CHANNEL) == null) {
            nm.createNotificationChannel(NotificationChannel(CHANNEL, "DopaGuard", NotificationManager.IMPORTANCE_HIGH))
        }
        return nm
    }

    fun appName(ctx: Context, pkg: String): String = try {
        ctx.packageManager.getApplicationLabel(ctx.packageManager.getApplicationInfo(pkg, 0)).toString()
    } catch (_: PackageManager.NameNotFoundException) {
        pkg.substringAfterLast('.')
    }

    private fun open(ctx: Context, route: String, code: Int): PendingIntent =
        PendingIntent.getActivity(ctx, code, Intent(ctx, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            putExtra(MainActivity.EXTRA_ROUTE, route)
        }, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)

    private fun action(ctx: Context, label: String, code: Int, extras: Map<String, String>): Notification.Action {
        val i = Intent(ctx, ActionReceiver::class.java).apply { extras.forEach { (k, v) -> putExtra(k, v) } }
        val pi = PendingIntent.getBroadcast(ctx, code, i, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        return Notification.Action.Builder(Icon.createWithResource(ctx, R.mipmap.ic_launcher), label, pi).build()
    }

    private fun show(ctx: Context, id: Int, title: String, body: String, route: String, vararg actions: Notification.Action) {
        val n = Notification.Builder(ctx, CHANNEL)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setContentIntent(open(ctx, route, id))
            .setAutoCancel(true)
            .apply { actions.forEach { addAction(it) } }
            .build()
        try {
            nm(ctx).notify(id, n)
        } catch (_: SecurityException) {
            // Notifications permission off — nothing to show.
        }
    }

    fun cancel(ctx: Context, id: Int) = nm(ctx).cancel(id)

    const val ID_WAKE = 11
    const val ID_MORNING = 12
    const val ID_LIMIT = 13
    const val ID_GAMING = 14
    const val ID_SURVEY = 15

    fun wakeCheck(ctx: Context, day: String, ts: Long) {
        val t = Engine.hhmm(ts)
        show(ctx, ID_WAKE, "Good morning ☀️", "Did you wake up around $t?", "/wake?day=$day&guess=$t",
            action(ctx, "Yes", ID_WAKE * 10 + 1, mapOf("action" to "wake_yes", "day" to day)),
            Notification.Action.Builder(Icon.createWithResource(ctx, R.mipmap.ic_launcher), "No, set time", open(ctx, "/wake?day=$day&guess=$t", ID_WAKE * 10 + 2)).build())
    }

    fun morningPlan(ctx: Context, store: Store, day: String) {
        val plan = store.plan ?: return
        val ml = plan.optJSONObject("morning_lock") ?: return
        if (plan.optBoolean("is_baseline", true) || !ml.optBoolean("enabled")) return
        if (store.tasksToday(day) >= ml.optInt("tasks_required", 3)) return
        show(ctx, ID_MORNING, "Plan your day", "Add 3 tasks to unlock your apps.", "/tasks")
    }

    fun limitWarning(ctx: Context, usedMin: Int, limitMin: Int) =
        show(ctx, ID_LIMIT, "You've used 80% of today's time.",
            "You've used ${fmt(usedMin)} of your ${fmt(limitMin)} limit. Take 5 more minutes, or call it a day.", "/home")

    fun gamingWarning(ctx: Context, leftMin: Int) =
        show(ctx, ID_GAMING, "$leftMin minutes of gaming left today.", "Other apps still have time left.", "/home")

    fun survey(ctx: Context) = show(ctx, ID_SURVEY, "How was today?", "Rate your top 2 apps in one tap.", "/survey")

    /** Pending suggestions from the server (file 03 §10). */
    fun suggestion(ctx: Context, s: JSONObject) {
        val id = s.getInt("id")
        val nid = 1000 + id
        val pkg = s.optString("package", "")
        val name = if (pkg.isNotEmpty()) appName(ctx, pkg) else ""
        fun a(label: String, response: String, k: Int) =
            action(ctx, label, nid * 10 + k, mapOf("action" to "suggestion", "id" to id.toString(), "response" to response, "package" to pkg, "nid" to nid.toString()))
        when (s.optString("kind")) {
            "add_app" -> show(ctx, nid, "You spent ${fmt(s.optInt("minutes_today"))} on $name today.", "Add it to your limited apps?", "/settings/limited",
                a("Add", "added", 1), a("Not now", "dismissed", 2), a("It's useful", "trusted", 3))
            "focus_auto_add" -> show(ctx, nid, "Focus Mode added $name to your locked apps.", "Tap \"It's useful\" if you need it.", "/settings/limited",
                a("OK", "accepted", 1), a("It's useful — don't lock it", "trusted", 2))
            "gaming_mode" -> show(ctx, nid, "Looks like you're a gamer 🎮", "Turn on Gaming Mode? Games get up to ¾ of your daily time. It starts tomorrow.", "/settings",
                a("Turn on", "accepted", 1), a("No thanks", "dismissed", 2))
        }
    }

    private fun fmt(min: Int): String = if (min < 60) "${min}m" else if (min % 60 == 0) "${min / 60}h" else "${min / 60}h ${min % 60}m"
}
