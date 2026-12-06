package com.example.dopaguard

import android.content.ContentValues
import android.content.Context
import android.content.SharedPreferences
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper
import org.json.JSONArray
import org.json.JSONObject

/**
 * Phone database (file 02 §3) + small key/value state shared by the service,
 * the accessibility service and the Flutter bridge.
 * Raw events never leave the phone; sessions / daily usage / lock events / answers are synced.
 */
class Store private constructor(ctx: Context) : SQLiteOpenHelper(ctx, "dopaguard_native.db", null, 2) {

    val prefs: SharedPreferences = ctx.getSharedPreferences("dg_native", Context.MODE_PRIVATE)

    override fun onCreate(db: SQLiteDatabase) {
        db.execSQL("CREATE TABLE raw_events (ts INTEGER NOT NULL, kind TEXT NOT NULL, pkg TEXT NOT NULL DEFAULT '')")
        db.execSQL("CREATE INDEX ix_raw_ts ON raw_events(ts)")
        db.execSQL("CREATE TABLE scroll_buckets (pkg TEXT NOT NULL, minute_ts INTEGER NOT NULL, count INTEGER NOT NULL, PRIMARY KEY (pkg, minute_ts))")
        db.execSQL("CREATE TABLE notif_events (ts INTEGER NOT NULL, pkg TEXT NOT NULL)")
        createClicks(db)
        // Upload queues: one JSON per row, `synced` flips to 1 when the server accepts it.
        db.execSQL("CREATE TABLE outbox (kind TEXT NOT NULL, id TEXT NOT NULL, json TEXT NOT NULL, synced INTEGER NOT NULL DEFAULT 0, updated INTEGER NOT NULL, PRIMARY KEY (kind, id))")
    }

    override fun onUpgrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) {
        if (oldVersion < 2) createClicks(db)
    }

    private fun createClicks(db: SQLiteDatabase) =
        db.execSQL("CREATE TABLE IF NOT EXISTS click_buckets (pkg TEXT NOT NULL, minute_ts INTEGER NOT NULL, count INTEGER NOT NULL, PRIMARY KEY (pkg, minute_ts))")

    // --- raw events --------------------------------------------------------------------------

    fun addRaw(ts: Long, kind: String, pkg: String = "") {
        writableDatabase.insert("raw_events", null, ContentValues().apply {
            put("ts", ts); put("kind", kind); put("pkg", pkg)
        })
    }

    data class Raw(val ts: Long, val kind: String, val pkg: String)

    fun raw(from: Long, to: Long = Long.MAX_VALUE): List<Raw> {
        val out = ArrayList<Raw>()
        readableDatabase.rawQuery("SELECT ts, kind, pkg FROM raw_events WHERE ts >= ? AND ts <= ? ORDER BY ts", arrayOf(from.toString(), to.toString())).use {
            while (it.moveToNext()) out.add(Raw(it.getLong(0), it.getString(1), it.getString(2)))
        }
        return out
    }

    fun addScroll(pkg: String, minuteTs: Long, n: Int) {
        // No UPSERT: Android 10 ships SQLite 3.22.
        val db = writableDatabase
        db.execSQL("UPDATE scroll_buckets SET count = count + ? WHERE pkg = ? AND minute_ts = ?", arrayOf<Any>(n, pkg, minuteTs))
        db.execSQL("INSERT OR IGNORE INTO scroll_buckets (pkg, minute_ts, count) VALUES (?, ?, ?)", arrayOf<Any>(pkg, minuteTs, n))
    }

    fun addClicks(pkg: String, minuteTs: Long, n: Int) {
        val db = writableDatabase
        db.execSQL("UPDATE click_buckets SET count = count + ? WHERE pkg = ? AND minute_ts = ?", arrayOf<Any>(n, pkg, minuteTs))
        db.execSQL("INSERT OR IGNORE INTO click_buckets (pkg, minute_ts, count) VALUES (?, ?, ?)", arrayOf<Any>(pkg, minuteTs, n))
    }

    /** All scroll (or click) events between two timestamps, every app. */
    fun total(table: String, from: Long, to: Long): Int =
        readableDatabase.rawQuery(
            "SELECT COALESCE(SUM(count), 0) FROM $table WHERE minute_ts >= ? AND minute_ts <= ?",
            arrayOf((from / 60_000 * 60_000).toString(), to.toString()),
        ).use { it.moveToFirst(); it.getInt(0) }

    /** Scroll events of [pkg] between two timestamps (minute buckets). */
    fun scrolls(pkg: String, from: Long, to: Long): Int =
        readableDatabase.rawQuery(
            "SELECT COALESCE(SUM(count), 0) FROM scroll_buckets WHERE pkg = ? AND minute_ts >= ? AND minute_ts <= ?",
            arrayOf(pkg, (from / 60_000 * 60_000).toString(), to.toString()),
        ).use { it.moveToFirst(); it.getInt(0) }

    fun addNotif(ts: Long, pkg: String) {
        writableDatabase.insert("notif_events", null, ContentValues().apply { put("ts", ts); put("pkg", pkg) })
    }

    fun notifsSince(from: Long): List<Pair<Long, String>> {
        val out = ArrayList<Pair<Long, String>>()
        readableDatabase.rawQuery("SELECT ts, pkg FROM notif_events WHERE ts >= ? ORDER BY ts", arrayOf(from.toString())).use {
            while (it.moveToNext()) out.add(it.getLong(0) to it.getString(1))
        }
        return out
    }

    /** Raw data retention (file 02 §3): 14 days for events/scrolls, 3 days for notifications. */
    fun prune(now: Long) {
        val d14 = (now - 14L * 86_400_000).toString()
        writableDatabase.delete("raw_events", "ts < ?", arrayOf(d14))
        writableDatabase.delete("scroll_buckets", "minute_ts < ?", arrayOf(d14))
        writableDatabase.delete("click_buckets", "minute_ts < ?", arrayOf(d14))
        writableDatabase.delete("notif_events", "ts < ?", arrayOf((now - 3L * 86_400_000).toString()))
        writableDatabase.delete("outbox", "synced = 1 AND updated < ?", arrayOf(d14))
    }

    // --- upload queue ---------------------------------------------------------------------------

    /** Upsert; a row whose JSON changed is queued again. */
    fun queue(kind: String, id: String, json: JSONObject) {
        val text = json.toString()
        val old = readableDatabase.rawQuery("SELECT json FROM outbox WHERE kind = ? AND id = ?", arrayOf(kind, id)).use {
            if (it.moveToFirst()) it.getString(0) else null
        }
        if (old == text) return
        writableDatabase.insertWithOnConflict("outbox", null, ContentValues().apply {
            put("kind", kind); put("id", id); put("json", text); put("synced", 0); put("updated", System.currentTimeMillis())
        }, SQLiteDatabase.CONFLICT_REPLACE)
    }

    fun pending(kind: String, limit: Int = 500): List<Pair<String, JSONObject>> {
        val out = ArrayList<Pair<String, JSONObject>>()
        readableDatabase.rawQuery("SELECT id, json FROM outbox WHERE kind = ? AND synced = 0 ORDER BY updated LIMIT ?", arrayOf(kind, limit.toString())).use {
            while (it.moveToNext()) out.add(it.getString(0) to JSONObject(it.getString(1)))
        }
        return out
    }

    fun markSynced(kind: String, ids: Collection<String>) {
        val db = writableDatabase
        db.beginTransaction()
        try {
            for (id in ids) db.execSQL("UPDATE outbox SET synced = 1 WHERE kind = ? AND id = ?", arrayOf(kind, id))
            db.setTransactionSuccessful()
        } finally {
            db.endTransaction()
        }
    }

    fun count(kind: String, synced: Boolean? = null): Int {
        val where = if (synced == null) "kind = ?" else "kind = ? AND synced = ${if (synced) 1 else 0}"
        return readableDatabase.rawQuery("SELECT COUNT(*) FROM outbox WHERE $where", arrayOf(kind)).use { it.moveToFirst(); it.getInt(0) }
    }

    fun all(kind: String): List<JSONObject> {
        val out = ArrayList<JSONObject>()
        readableDatabase.rawQuery("SELECT json FROM outbox WHERE kind = ? ORDER BY id", arrayOf(kind)).use {
            while (it.moveToNext()) out.add(JSONObject(it.getString(0)))
        }
        return out
    }

    fun wipe() {
        for (t in listOf("raw_events", "scroll_buckets", "click_buckets", "notif_events", "outbox")) writableDatabase.delete(t, null, null)
        prefs.edit().clear().apply()
    }

    // --- state from Flutter / the server --------------------------------------------------------------

    var apiUrl: String get() = prefs.getString("api_url", "") ?: ""; set(v) = prefs.edit().putString("api_url", v).apply()
    var deviceId: String get() = prefs.getString("device_id", "") ?: ""; set(v) = prefs.edit().putString("device_id", v).apply()
    var tracking: Boolean get() = prefs.getBoolean("tracking", false); set(v) = prefs.edit().putBoolean("tracking", v).apply()
    var paused: Boolean get() = prefs.getBoolean("paused", false); set(v) = prefs.edit().putBoolean("paused", v).apply()
    var wakeFixed: String? get() = prefs.getString("wake_fixed", null); set(v) = prefs.edit().putString("wake_fixed", v).apply()
    var lastSync: Long get() = prefs.getLong("last_sync", 0); set(v) = prefs.edit().putLong("last_sync", v).apply()
    var lastSyncError: String? get() = prefs.getString("last_sync_error", null); set(v) = prefs.edit().putString("last_sync_error", v).apply()

    /** Apps the user limited (used before the first plan arrives). */
    var tracked: Set<String>
        get() = jsonSet(prefs.getString("tracked", "[]"))
        set(v) = prefs.edit().putString("tracked", JSONArray(v.toList()).toString()).apply()

    /** The last plan (file 03 §5) — enforced offline. */
    var plan: JSONObject?
        get() = prefs.getString("plan", null)?.let { JSONObject(it) }
        set(v) = prefs.edit().putString("plan", v?.toString()).apply()

    fun tasksToday(day: String): Int = if (prefs.getString("tasks_day", null) == day) prefs.getInt("tasks_count", 0) else 0
    fun setTasks(day: String, n: Int) = prefs.edit().putString("tasks_day", day).putInt("tasks_count", n).apply()

    fun flag(key: String): Boolean = prefs.getBoolean(key, false)
    fun setFlag(key: String, v: Boolean = true) = prefs.edit().putBoolean(key, v).apply()
    fun long(key: String): Long = prefs.getLong(key, 0)
    fun setLong(key: String, v: Long) = prefs.edit().putLong(key, v).apply()
    fun str(key: String): String? = prefs.getString(key, null)
    fun setStr(key: String, v: String?) = prefs.edit().putString(key, v).apply()

    companion object {
        @Volatile private var instance: Store? = null
        fun get(ctx: Context): Store = instance ?: synchronized(this) {
            instance ?: Store(ctx.applicationContext).also { instance = it }
        }

        fun jsonSet(s: String?): Set<String> {
            val a = JSONArray(s ?: "[]")
            return (0 until a.length()).map { a.getString(it) }.toSet()
        }
    }
}
