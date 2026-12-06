package com.example.dopaguard

import android.content.Context
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import org.json.JSONObject
import java.util.Calendar
import java.util.UUID

/**
 * Screen sessions (unlock → screen off) with the 17 inputs of the ML team's model
 * (ML/Final_Notebook_ML.ipynb, cell 18). The server adds the 21 engineered features and scores them.
 */
object PhoneSessions {
    data class Screen(val start: Long, val end: Long)

    // App categories of the training data that the model uses.
    private val SOCIAL = setOf(
        "com.zhiliaoapp.musically", "com.ss.android.ugc.trill", "com.instagram.android", "com.facebook.katana",
        "com.facebook.lite", "com.snapchat.android", "com.twitter.android", "com.reddit.frontpage",
        "com.pinterest", "com.linkedin.android", "com.tumblr", "com.zhiliaoapp.musically.go",
    )
    private val VIDEO = setOf(
        "com.google.android.youtube", "com.netflix.mediaclient", "tv.twitch.android.app", "com.amazon.avod.thirdpartyclient",
        "net.mbc.shahid", "com.disney.disneyplus", "com.google.android.apps.youtube.music",
    )
    private val COMMUNICATION = setOf(
        "com.whatsapp", "com.whatsapp.w4b", "org.telegram.messenger", "com.facebook.orca", "com.viber.voip",
        "org.thoughtcrime.securesms", "com.google.android.gm", "com.google.android.apps.messaging", "com.android.mms",
        "com.google.android.dialer", "com.android.contacts", "com.android.incallui", "com.microsoft.teams", "us.zoom.videomeetings",
        "com.discord", "com.skype.raider", "com.huawei.email", "com.huawei.contacts", "com.samsung.android.messaging",
    )
    private val INTERNET = setOf(
        "com.android.chrome", "org.mozilla.firefox", "com.opera.browser", "com.opera.mini.native", "com.microsoft.emmx",
        "com.brave.browser", "com.sec.android.app.sbrowser", "com.huawei.browser", "com.UCMobile.intl", "com.duckduckgo.mobile.android",
    )

    private val catCache = HashMap<String, String>()

    /** social / video / communication / gaming / internet / other. */
    fun category(ctx: Context, pkg: String): String = catCache.getOrPut(pkg) {
        when {
            pkg in SOCIAL -> "social"
            pkg in VIDEO -> "video"
            pkg in COMMUNICATION -> "communication"
            pkg in INTERNET -> "internet"
            Engine.isGame(ctx, pkg) -> "gaming"
            else -> try {
                when (ctx.packageManager.getApplicationInfo(pkg, 0).category) {
                    ApplicationInfo.CATEGORY_SOCIAL -> "social"
                    ApplicationInfo.CATEGORY_VIDEO -> "video"
                    else -> "other"
                }
            } catch (_: PackageManager.NameNotFoundException) {
                "other"
            }
        }
    }

    /** Unlock → screen off periods (a screen-on without unlock is a "glance"). */
    fun screens(raw: List<Store.Raw>, now: Long): List<Pair<Screen, Boolean>> {
        val out = ArrayList<Pair<Screen, Boolean>>() // (period, still open)
        var start = -1L
        // Phones without a lock screen never send UNLOCK: then a screen-on starts the session.
        val noLock = raw.none { it.kind == "UNLOCK" || it.kind == "USER_PRESENT" }
        for (r in raw) {
            when (r.kind) {
                "UNLOCK", "USER_PRESENT" -> if (start < 0) start = r.ts
                "SCREEN_ON" -> if (noLock && start < 0) start = r.ts
                "SCREEN_OFF" -> if (start >= 0) {
                    out.add(Screen(start, r.ts) to false)
                    start = -1
                }
            }
        }
        if (start >= 0) out.add(Screen(start, now) to true)
        return out.filter { it.first.end - it.first.start >= 10_000 } // the notebook drops < 10 s
    }

    fun queue(ctx: Context, store: Store, raw: List<Store.Raw>, apps: List<Engine.Sess>, limited: Set<String>, now: Long) {
        val screens = screens(raw, now)
        val notifs = store.notifsSince(raw.firstOrNull()?.ts ?: now)
        val screenOns = raw.filter { it.kind == "SCREEN_ON" }.map { it.ts }
        for ((i, pair) in screens.withIndex()) {
            val (s, open) = pair
            if (open) continue
            val prev = screens.getOrNull(i - 1)?.first
            val inSession = apps.filter { it.start < s.end && it.end > s.start }
            val dur = (s.end - s.start) / 1000.0
            val mins = dur / 60
            val time = HashMap<String, Double>()
            var limitedSec = 0.0
            for (a in inSession) {
                val sec = (minOf(a.end, s.end) - maxOf(a.start, s.start)) / 1000.0
                if (sec <= 0) continue
                val c = category(ctx, a.pkg)
                time[c] = (time[c] ?: 0.0) + sec
                if (a.pkg in limited) limitedSec += sec
            }
            fun ratio(c: String) = ((time[c] ?: 0.0) / dur.coerceAtLeast(1.0)).coerceIn(0.0, 1.0)
            // Apps opened while their latest event was a notification (notebook: opened_after_notif).
            var openedAfterNotif = 0
            for (a in apps.filter { it.start in s.start..s.end }) {
                val lastUse = apps.lastOrNull { it.pkg == a.pkg && it.end <= a.start }?.end ?: Long.MIN_VALUE
                if (notifs.any { it.second == a.pkg && it.first in lastUse..a.start }) openedAfterNotif++
            }
            val cal = Calendar.getInstance().apply { timeInMillis = s.start }
            val hour = cal.get(Calendar.HOUR_OF_DAY)
            val glances = if (prev == null) 0 else (screenOns.count { it > prev.end && it < s.start } - 1).coerceAtLeast(0)
            val id = UUID.nameUUIDFromBytes("${store.deviceId}|screen|${s.start}".toByteArray()).toString()
            store.queue("phone_sessions", id, JSONObject().apply {
                put("id", id)
                put("start_ts", Engine.iso(s.start))
                put("end_ts", Engine.iso(s.end))
                put("limited_sec", limitedSec.toInt())
                put("duration_sec", dur)
                put("click_per_min", r2(store.total("click_buckets", s.start, s.end) / mins))
                put("scroll_per_min", r2(store.total("scroll_buckets", s.start, s.end) / mins))
                put("social_media_ratio", r2(ratio("social")))
                put("visual_entertainment_ratio", r2(ratio("video")))
                put("communication_ratio", r2(ratio("communication")))
                put("gaming_ratio", r2(ratio("gaming")))
                put("internet_ratio", r2(ratio("internet")))
                put("app_switches_session", apps.count { it.start in s.start..s.end })
                put("time_since_last_session_sec", if (prev == null) JSONObject.NULL else (s.start - prev.end) / 1000.0)
                put("glances_since_last_session", glances)
                put("hour_of_day", hour)
                put("is_night", if (hour >= 22 || hour <= 5) 1 else 0)
                put("weekday", (cal.get(Calendar.DAY_OF_WEEK) + 5) % 7) // Monday = 0, like the training data
                put("sessions_last_1h", screens.count { it.first.start in (s.start - 3_600_000) until s.start })
                put("notif_posted", notifs.count { it.first in s.start..s.end })
                put("app_opened_after_notif", openedAfterNotif)
            })
        }
    }

    private fun r2(v: Double) = Math.round(v * 100) / 100.0
}
