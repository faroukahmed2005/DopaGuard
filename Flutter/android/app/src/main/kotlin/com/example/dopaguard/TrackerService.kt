package com.example.dopaguard

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.os.IBinder

/** Foreground service: the minute tick of [Engine] (spike S1/S2/S8/S10 ✅). */
class TrackerService : Service() {
    private lateinit var worker: Handler
    private lateinit var thread: HandlerThread

    private val screenReceiver = object : BroadcastReceiver() {
        override fun onReceive(c: Context, i: Intent) {
            // Before Android 9 UsageStats has no unlock / screen events.
            if (Build.VERSION.SDK_INT >= 28) return
            val kind = when (i.action) {
                Intent.ACTION_USER_PRESENT -> "USER_PRESENT"
                Intent.ACTION_SCREEN_OFF -> "SCREEN_OFF"
                else -> return
            }
            Store.get(c).addRaw(System.currentTimeMillis(), kind)
        }
    }

    private val tick = object : Runnable {
        override fun run() {
            try {
                Engine.tick(this@TrackerService)
            } catch (e: Exception) {
                Store.get(this@TrackerService).setStr("last_error", "${e.javaClass.simpleName}: ${e.message}")
            }
            worker.postDelayed(this, TICK_MS)
        }
    }

    override fun onCreate() {
        super.onCreate()
        startAsForeground()
        thread = HandlerThread("dg-tracker").apply { start() }
        worker = Handler(thread.looper)
        registerReceiver(screenReceiver, IntentFilter().apply {
            addAction(Intent.ACTION_USER_PRESENT)
            addAction(Intent.ACTION_SCREEN_OFF)
        })
        running = true
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        worker.removeCallbacks(tick)
        worker.post(tick)
        return START_STICKY
    }

    private fun startAsForeground() {
        val nm = getSystemService(NotificationManager::class.java)
        nm.createNotificationChannel(NotificationChannel(CHANNEL, "Tracking", NotificationManager.IMPORTANCE_MIN))
        val open = PendingIntent.getActivity(this, 0, Intent(this, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE)
        val n = Notification.Builder(this, CHANNEL)
            .setContentTitle("DopaGuard is on")
            .setContentText("Measuring your phone use.")
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentIntent(open)
            .setOngoing(true)
            .build()
        if (Build.VERSION.SDK_INT >= 34) startForeground(NOTIF_ID, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        else startForeground(NOTIF_ID, n)
    }

    override fun onDestroy() {
        worker.removeCallbacks(tick)
        thread.quitSafely()
        runCatching { unregisterReceiver(screenReceiver) }
        running = false
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    companion object {
        private const val CHANNEL = "dg_tracking"
        private const val NOTIF_ID = 7
        private const val TICK_MS = 60_000L
        @Volatile var running = false

        fun start(ctx: Context) = ctx.startForegroundService(Intent(ctx, TrackerService::class.java))
        fun stop(ctx: Context) = ctx.stopService(Intent(ctx, TrackerService::class.java))
    }
}
