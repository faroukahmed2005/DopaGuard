package com.example.dopaguard

import android.Manifest
import android.app.AppOpsManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.os.Process
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.io.File

/** Bridge between Flutter (`lib/core/platform/android_platform_service.dart`) and the native layer. */
class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var pendingRoute: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        pendingRoute = intent?.getStringExtra(EXTRA_ROUTE)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dopaguard/native").also { ch ->
            ch.setMethodCallHandler { call, result ->
                try {
                    result.success(handle(call))
                } catch (e: Exception) {
                    result.error("native", e.message, null)
                }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        intent.getStringExtra(EXTRA_ROUTE)?.let { channel?.invokeMethod("openRoute", it) }
    }

    private val store get() = Store.get(this)

    private fun handle(call: MethodCall): Any? = when (call.method) {
        "initialRoute" -> pendingRoute.also { pendingRoute = null }
        "permissions" -> permissions()
        "openPermission" -> openPermission(call.argument<String>("name")!!)
        "installedApps" -> installedApps()
        "usageToday" -> Engine.usageToday(this)
        "configure" -> {
            call.argument<String>("apiUrl")?.let { store.apiUrl = it }
            call.argument<String>("deviceId")?.let { store.deviceId = it }
            call.argument<List<String>>("tracked")?.let { store.tracked = it.toSet() }
            if (call.hasArgument("wakeFixed")) store.wakeFixed = call.argument<String>("wakeFixed")
            call.argument<Boolean>("paused")?.let { store.paused = it }
            null
        }
        "startTracking" -> { store.tracking = true; TrackerService.start(this); null }
        "stopTracking" -> { store.tracking = false; TrackerService.stop(this); null }
        "isTracking" -> TrackerService.running
        "setPlan" -> { store.plan = JSONObject(call.argument<String>("json")!!); null }
        "setTasks" -> {
            val (day, _) = Engine.currentDay(store, System.currentTimeMillis())
            store.setTasks(day, call.argument<Int>("count") ?: 0)
            null
        }
        "currentDay" -> Engine.currentDay(store, System.currentTimeMillis()).let { (day, wake) ->
            mapOf("day" to day, "wake" to if (Engine.wakeOf(store, day) > 0) Engine.hhmm(wake) else null)
        }
        "setWake" -> {
            val day = call.argument<String>("day")!!
            val (h, m) = call.argument<String>("time")!!.split(":").map { it.toInt() }
            val ts = java.util.Calendar.getInstance().run {
                time = Engine.run { java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US).parse(day)!! }
                set(java.util.Calendar.HOUR_OF_DAY, h); set(java.util.Calendar.MINUTE, m); timeInMillis
            }
            Engine.setWake(store, day, ts, call.argument<String>("source") ?: "user")
            Notifier.cancel(this, Notifier.ID_WAKE)
            null
        }
        "bypass" -> { Limits.bypass(this, call.argument<String>("package")!!, call.argument<String>("reason") ?: "morning_lock"); null }
        "logLock" -> {
            Limits.logLock(this, call.argument<String>("package")!!, call.argument<String>("reason")!!, call.argument<String>("action")!!)
            null
        }
        "surveyAnswered" -> {
            val (day, _) = Engine.currentDay(store, System.currentTimeMillis())
            store.setFlag("survey_done_$day")
            Notifier.cancel(this, Notifier.ID_SURVEY)
            null
        }
        "syncNow" -> Sync.run(this)
        "status" -> mapOf(
            "tracking" to TrackerService.running,
            "lastSync" to store.lastSync,
            "lastSyncError" to store.lastSyncError,
            "lastError" to store.str("last_error"),
            "sessions" to store.count("sessions"),
            "sessionsPending" to store.count("sessions", synced = false),
            "dailyPending" to store.count("daily_usage", synced = false),
            "lockEventsPending" to store.count("lock_events", synced = false),
            "hasPlan" to (store.plan != null),
            "apiUrl" to store.apiUrl,
        )
        "exportCsv" -> { exportCsv(); null }
        "wipe" -> { TrackerService.stop(this); store.wipe(); null }
        "moveToBack" -> { moveTaskToBack(true); null }
        else -> throw IllegalArgumentException("Unknown method ${call.method}")
    }

    private fun permissions(): Map<String, Boolean> {
        val ops = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        @Suppress("DEPRECATION")
        val usage = ops.checkOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), packageName) == AppOpsManager.MODE_ALLOWED
        val acc = ComponentName(this, DgAccessibilityService::class.java).flattenToString()
        val enabled = Settings.Secure.getString(contentResolver, Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES) ?: ""
        val notif = Build.VERSION.SDK_INT < 33 || checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
        val battery = (getSystemService(Context.POWER_SERVICE) as PowerManager).isIgnoringBatteryOptimizations(packageName)
        return mapOf(
            "usageAccess" to usage,
            "accessibility" to enabled.split(':').any { it.equals(acc, ignoreCase = true) },
            "overlay" to Settings.canDrawOverlays(this),
            "notifications" to notif,
            "battery" to battery,
        )
    }

    private fun openPermission(name: String): Any? {
        val pkgUri = Uri.parse("package:$packageName")
        when (name) {
            "usageAccess" -> startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
            "accessibility" -> startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
            "overlay" -> startActivity(Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, pkgUri))
            "notifications" -> if (Build.VERSION.SDK_INT >= 33) requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 1)
            "battery" -> startActivity(Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, pkgUri))
            "appInfo" -> startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkgUri))
        }
        return null
    }

    /** Launcher apps (needs the <queries> launcher intent, no QUERY_ALL_PACKAGES). */
    private fun installedApps(): List<Map<String, Any>> {
        val pm = packageManager
        val launcher = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        return pm.queryIntentActivities(launcher, 0)
            .map { it.activityInfo.applicationInfo }
            .distinctBy { it.packageName }
            .filter { it.packageName != packageName }
            .map { ai ->
                mapOf(
                    "package" to ai.packageName,
                    "name" to pm.getApplicationLabel(ai).toString(),
                    "isGame" to Engine.isGame(this, ai.packageName),
                    "category" to category(ai),
                )
            }
            .sortedBy { (it["name"] as String).lowercase() }
    }

    private fun category(ai: ApplicationInfo): String = when (ai.category) {
        ApplicationInfo.CATEGORY_GAME -> "Game"
        ApplicationInfo.CATEGORY_SOCIAL -> "Social"
        ApplicationInfo.CATEGORY_VIDEO -> "Video"
        ApplicationInfo.CATEGORY_AUDIO -> "Music"
        ApplicationInfo.CATEGORY_NEWS -> "News"
        ApplicationInfo.CATEGORY_PRODUCTIVITY -> "Productivity"
        ApplicationInfo.CATEGORY_IMAGE -> "Photos"
        ApplicationInfo.CATEGORY_MAPS -> "Maps"
        else -> "App"
    }

    /** Settings → Export data: sessions + daily usage as CSV (file 01 names), shared via the share sheet. */
    private fun exportCsv() {
        val dir = File(cacheDir, "export").apply { mkdirs() }
        val id8 = store.deviceId.take(8)
        val stamp = Engine.dayKey(System.currentTimeMillis()).replace("-", "")
        val files = listOf("sessions", "daily_usage").map { kind ->
            val rows = store.all(kind)
            val cols = rows.firstOrNull()?.keys()?.asSequence()?.toList() ?: emptyList()
            File(dir, "${kind}_${id8}_$stamp.csv").apply {
                writeText(buildString {
                    appendLine(cols.joinToString(","))
                    for (r in rows) appendLine(cols.joinToString(",") { c -> csv(r.opt(c)) })
                })
            }
        }
        val uris = ArrayList(files.map { FileProvider.getUriForFile(this, "$packageName.files", it) })
        startActivity(Intent.createChooser(Intent(Intent.ACTION_SEND_MULTIPLE).apply {
            type = "text/csv"
            putParcelableArrayListExtra(Intent.EXTRA_STREAM, uris)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }, "Export DopaGuard data"))
    }

    private fun csv(v: Any?): String = when (v) {
        null, JSONObject.NULL -> ""
        is Boolean -> if (v) "1" else "0"
        is JSONArray -> "\"${v.join(";").replace("\"", "")}\""
        else -> v.toString().let { if (it.contains(',')) "\"$it\"" else it }
    }

    companion object {
        const val EXTRA_ROUTE = "route"
    }
}
