package com.example.dopaguard

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder

/**
 * `POST /sync` every 30 min (and when the app opens), then `GET /plan/today` and
 * `GET /suggestions/pending` (file 03 §5, §6, §10). If the server is off, rows stay queued.
 */
object Sync {
    @Volatile private var running = false

    fun runAsync(ctx: Context) {
        if (running) return
        Thread { run(ctx) }.start()
    }

    /** Returns null on success, or the error message. */
    @Synchronized
    fun run(ctx: Context): String? {
        val store = Store.get(ctx)
        if (store.apiUrl.isBlank() || store.deviceId.isBlank()) return "Not connected to a server"
        running = true
        try {
            val kinds = listOf("phone_sessions", "sessions", "daily_usage", "lock_events", "suggestion_responses")
            val batch = kinds.associateWith { store.pending(it) }
            val body = JSONObject()
            for ((kind, rows) in batch) body.put(kind, JSONArray(rows.map { it.second }))
            val res = http(store, "POST", "/sync", body)
            val rejected = HashSet<String>()
            res.optJSONArray("rejected")?.let { a -> for (i in 0 until a.length()) rejected.add(a.getJSONObject(i).optString("id")) }
            for ((kind, rows) in batch) store.markSynced(kind, rows.map { it.first }) // rejected rows are not retried
            if (rejected.isNotEmpty()) store.lastSyncError = "Server rejected ${rejected.size} rows"

            refreshPlan(ctx)

            val shown = Store.jsonSet(store.str("suggestions_shown"))
            val pending = http(store, "GET", "/suggestions/pending").optJSONArray("items") ?: JSONArray()
            val now = HashSet(shown)
            for (i in 0 until pending.length()) {
                val s = pending.getJSONObject(i)
                val id = s.getInt("id").toString()
                if (id !in shown) Notifier.suggestion(ctx, s)
                now.add(id)
            }
            store.setStr("suggestions_shown", JSONArray(now.toList()).toString())
            store.lastSync = System.currentTimeMillis()
            if (rejected.isEmpty()) store.lastSyncError = null
            return null
        } catch (e: Exception) {
            store.lastSyncError = e.message ?: e.javaClass.simpleName
            store.lastSync = System.currentTimeMillis() // try again in 30 min, not every minute
            return store.lastSyncError
        } finally {
            running = false
        }
    }

    fun refreshPlan(ctx: Context) {
        val store = Store.get(ctx)
        val (day, wake) = Engine.currentDay(store, System.currentTimeMillis())
        val wakeQ = if (Engine.wakeOf(store, day) > 0) "&wake_ts=" + URLEncoder.encode(Engine.iso(wake), "UTF-8") else ""
        store.plan = http(store, "GET", "/plan/today?date=$day$wakeQ")
    }

    private fun http(store: Store, method: String, path: String, body: JSONObject? = null): JSONObject {
        val c = URL(store.apiUrl.trimEnd('/') + path).openConnection() as HttpURLConnection
        c.requestMethod = method
        c.connectTimeout = 10_000
        c.readTimeout = 20_000
        c.setRequestProperty("Accept", "application/json")
        c.setRequestProperty("X-Device-Id", store.deviceId)
        if (body != null) {
            c.doOutput = true
            c.setRequestProperty("Content-Type", "application/json")
            c.outputStream.use { it.write(body.toString().toByteArray()) }
        }
        val code = c.responseCode
        val text = (if (code < 400) c.inputStream else c.errorStream)?.bufferedReader()?.use { it.readText() } ?: ""
        c.disconnect()
        if (code >= 400) throw IllegalStateException("HTTP $code ${text.take(200)}")
        return if (text.isBlank()) JSONObject() else JSONObject(text)
    }
}
