package com.example.mymoney

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.net.Uri
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONArray
import org.json.JSONObject
import java.text.DecimalFormat
import kotlin.math.abs
import kotlin.math.max

object MyMoneyWidgetHelpers {
    private const val SNAPSHOT_KEY = "mymoney_widget_snapshot"
    private const val CUSTOMIZATION_KEY = "mymoney_widget_customization"
    private const val HIDE_AMOUNTS_KEY = "mymoney_widget_hide_amounts"
    private val EMERALD = Color.parseColor("#064635")
    private val EMERALD_LIGHT = Color.parseColor("#D5E3DC")
    private val TEXT_MUTED = Color.parseColor("#596579")

    fun loadSnapshot(context: Context): JSONObject? {
        return try {
            val prefs = HomeWidgetPlugin.getData(context)
            val raw = prefs.getString(SNAPSHOT_KEY, null) ?: return null
            if (raw.isBlank()) return null
            JSONObject(raw)
        } catch (_: Exception) {
            null
        }
    }

    fun loadCustomization(context: Context): JSONObject {
        return try {
            val prefs = HomeWidgetPlugin.getData(context)
            val raw = prefs.getString(CUSTOMIZATION_KEY, null)
            if (raw != null && raw.isNotBlank()) JSONObject(raw) else JSONObject()
        } catch (_: Exception) {
            JSONObject()
        }
    }

    fun isHidden(context: Context): Boolean {
        return try {
            val prefs = HomeWidgetPlugin.getData(context)
            val custom = loadCustomization(context)
            if (custom.has("hideBalance")) {
                custom.optBoolean("hideBalance", false)
            } else {
                prefs.getBoolean(HIDE_AMOUNTS_KEY, false)
            }
        } catch (_: Exception) {
            false
        }
    }

    fun toggleHidden(context: Context): Boolean {
        val prefs = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
        val custom = loadCustomization(context)
        val next = !isHidden(context)
        custom.put("hideBalance", next)
        prefs.edit()
            .putString(CUSTOMIZATION_KEY, custom.toString())
            .putBoolean(HIDE_AMOUNTS_KEY, next)
            .apply()
        return next
    }

    fun maskMoney(symbol: String = "₹", length: Int = 5): String {
        return "$symbol${"•".repeat(length.coerceIn(4, 8))}"
    }

    fun formatOrMask(
        amount: Double,
        hidden: Boolean,
        symbol: String = "₹",
        decimals: Boolean = true,
        maskLength: Int = 5
    ): String {
        return if (hidden) maskMoney(symbol, maskLength)
        else formatMoney(amount, symbol, decimals)
    }

    fun launchIntent(context: Context, uriString: String) =
        HomeWidgetLaunchIntent.getActivity(
            context,
            if (uriString.startsWith("mymoney://add")) {
                QuickAddWidgetActivity::class.java
            } else {
                MainActivity::class.java
            },
            Uri.parse(uriString)
        )

    fun formatMoney(amount: Double, symbol: String = "₹", decimals: Boolean = true): String {
        val sign = if (amount < 0) "-" else ""
        val absVal = abs(amount)
        val formatted = if (decimals) {
            DecimalFormat("#,##0.00").format(absVal)
        } else {
            DecimalFormat("#,##0").format(absVal)
        }
        return "$sign$symbol$formatted"
    }

    fun renderSparklineBitmap(dailyArray: JSONArray?): Bitmap {
        val width = 420
        val height = 110
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)

        val values = mutableListOf<Double>()
        val labels = mutableListOf<String>()
        if (dailyArray != null && dailyArray.length() > 0) {
            for (i in 0 until dailyArray.length()) {
                val obj = dailyArray.optJSONObject(i) ?: continue
                values.add(max(0.0, obj.optDouble("amount", 0.0)))
                labels.add(obj.optString("dayLabel", "").take(3))
            }
        }
        if (values.isEmpty()) {
            repeat(7) {
                values.add(0.0)
                labels.add("")
            }
        }

        val maxVal = values.maxOrNull()?.takeIf { it > 0.0 } ?: 1.0
        val count = values.size
        val gap = 14f
        val barAreaHeight = 76f
        val topPadding = 8f
        val barWidth = (width - gap * (count + 1)) / count.toFloat()

        val barPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.FILL }
        val textPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = TEXT_MUTED
            textSize = 20f
            textAlign = Paint.Align.CENTER
        }

        for (i in 0 until count) {
            val left = gap + i * (barWidth + gap)
            val right = left + barWidth
            val ratio = (values[i] / maxVal).toFloat().coerceIn(0f, 1f)
            val barH = max(8f, ratio * barAreaHeight)
            val bottom = topPadding + barAreaHeight
            val top = bottom - barH

            // Background track
            barPaint.color = EMERALD_LIGHT
            canvas.drawRoundRect(
                RectF(left, topPadding, right, bottom),
                10f,
                10f,
                barPaint
            )

            // Value bar
            barPaint.color = EMERALD
            canvas.drawRoundRect(
                RectF(left, top, right, bottom),
                10f,
                10f,
                barPaint
            )

            if (labels[i].isNotEmpty()) {
                canvas.drawText(labels[i], (left + right) / 2f, height - 6f, textPaint)
            }
        }
        return bitmap
    }
}
