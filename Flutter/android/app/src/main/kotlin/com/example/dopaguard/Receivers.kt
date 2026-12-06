package com.example.dopaguard

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import org.json.JSONArray
import org.json.JSONObject

/** Restarts tracking after a reboot (spike S9 ✅). */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(ctx: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED && intent.action != "android.intent.action.QUICKBOOT_POWERON") return
        if (Store.get(ctx).tracking) TrackerService.start(ctx)
    }
}

/** Buttons on the notifications: wake check "Yes", suggestion answers. */
class ActionReceiver : BroadcastReceiver() {
    override fun onReceive(ctx: Context, intent: Intent) {
        val store = Store.get(ctx)
        when (intent.getStringExtra("action")) {
            "wake_yes" -> {
                val day = intent.getStringExtra("day") ?: return
                store.setStr("wake_src_$day", "confirmed")
                Notifier.cancel(ctx, Notifier.ID_WAKE)
            }
            "suggestion" -> {
                val id = intent.getStringExtra("id") ?: return
                val response = intent.getStringExtra("response") ?: return
                val pkg = intent.getStringExtra("package").orEmpty()
                store.queue("suggestion_responses", id, JSONObject().put("suggestion_id", id.toInt()).put("response", response))
                // Apply locally right away; the server confirms on the next sync.
                if (pkg.isNotEmpty() && response == "added") store.tracked = store.tracked + pkg
                if (pkg.isNotEmpty() && response == "trusted") {
                    store.tracked = store.tracked - pkg
                    store.plan?.let { plan ->
                        val locked = plan.optJSONArray("locked_packages") ?: JSONArray()
                        val keep = (0 until locked.length()).map { locked.getString(it) }.filter { it != pkg }
                        store.plan = plan.put("locked_packages", JSONArray(keep))
                    }
                }
                intent.getStringExtra("nid")?.toIntOrNull()?.let { Notifier.cancel(ctx, it) }
                Sync.runAsync(ctx)
            }
        }
    }
}
