package com.example.mymoney

import android.content.Context
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.EventChannel
import org.json.JSONArray
import org.json.JSONObject

object TxDetectionStore {
    private const val PREF_NAME = "mymoney_tx_detector"
    private const val KEY_QUEUE = "pending_events"
    private const val KEY_ENABLED = "detection_enabled"

    @Volatile
    var eventSink: EventChannel.EventSink? = null

    private val mainHandler = Handler(Looper.getMainLooper())

    fun isEnabled(context: Context): Boolean {
        return context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE)
            .getBoolean(KEY_ENABLED, true)
    }

    fun setEnabled(context: Context, enabled: Boolean) {
        context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE)
            .edit()
            .putBoolean(KEY_ENABLED, enabled)
            .apply()
    }

    @Synchronized
    fun enqueue(
        context: Context,
        sourcePackage: String,
        text: String,
        timestampMillis: Long
    ) {
        if (!isEnabled(context) || text.isBlank()) return

        val sink = eventSink
        if (sink != null) {
            val payload = mapOf(
                "sourcePackage" to sourcePackage,
                "text" to text,
                "timestampMillis" to timestampMillis
            )
            mainHandler.post { sink.success(payload) }
            return
        }

        val prefs = context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE)
        val arr = try {
            JSONArray(prefs.getString(KEY_QUEUE, "[]") ?: "[]")
        } catch (_: Exception) {
            JSONArray()
        }
        val obj = JSONObject()
            .put("sourcePackage", sourcePackage)
            .put("text", text)
            .put("timestampMillis", timestampMillis)
        arr.put(obj)
        // Keep queue bounded to last 50 events
        val bounded = JSONArray()
        val start = if (arr.length() > 50) arr.length() - 50 else 0
        for (i in start until arr.length()) {
            bounded.put(arr.get(i))
        }
        prefs.edit().putString(KEY_QUEUE, bounded.toString()).apply()
    }

    @Synchronized
    fun drain(context: Context): List<Map<String, Any>> {
        val prefs = context.getSharedPreferences(PREF_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_QUEUE, "[]") ?: "[]"
        prefs.edit().putString(KEY_QUEUE, "[]").apply()

        val result = mutableListOf<Map<String, Any>>()
        try {
            val arr = JSONArray(raw)
            for (i in 0 until arr.length()) {
                val obj = arr.getJSONObject(i)
                result.add(
                    mapOf(
                        "sourcePackage" to obj.optString("sourcePackage", "sms"),
                        "text" to obj.optString("text", ""),
                        "timestampMillis" to obj.optLong("timestampMillis", System.currentTimeMillis())
                    )
                )
            }
        } catch (_: Exception) {
        }
        return result
    }
}
