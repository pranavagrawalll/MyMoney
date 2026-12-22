package com.example.mymoney

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.graphics.Color
import android.view.View
import android.widget.RemoteViews

class MarketRatesWidgetProvider : AppWidgetProvider() {
    private val rowIds = intArrayOf(
        R.id.tv_market_row_1,
        R.id.tv_market_row_2,
        R.id.tv_market_row_3,
        R.id.tv_market_row_4
    )

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val snapshot = MyMoneyWidgetHelpers.loadSnapshot(context)
        val markets = snapshot?.optJSONArray("marketRates")

        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_market_rates)
            if (markets == null || markets.length() == 0) {
                views.setViewVisibility(rowIds[0], View.VISIBLE)
                views.setTextViewText(rowIds[0], "Open Live Markets to cache rates")
                views.setTextColor(rowIds[0], Color.parseColor("#596579"))
                for (i in 1 until rowIds.size) {
                    views.setViewVisibility(rowIds[i], View.GONE)
                }
            } else {
                for (i in rowIds.indices) {
                    val obj = if (i < markets.length()) markets.optJSONObject(i) else null
                    if (obj == null) {
                        views.setViewVisibility(rowIds[i], View.GONE)
                        continue
                    }
                    val label = obj.optString("label", obj.optString("symbol", ""))
                    val price = obj.optDouble("price", 0.0)
                    val unit = obj.optString("unit", "")
                    val unitSuffix = if (unit.isNotEmpty()) "/$unit" else ""
                    val hasDelta = !obj.isNull("changePercent")
                    val delta = if (hasDelta) obj.optDouble("changePercent", 0.0) else 0.0
                    val deltaText = if (hasDelta) {
                        val sign = if (delta >= 0) "+" else ""
                        "  $sign${String.format("%.2f", delta)}%"
                    } else {
                        ""
                    }
                    val text = "$label   ${MyMoneyWidgetHelpers.formatMoney(price, "₹", decimals = true)}$unitSuffix$deltaText"
                    views.setViewVisibility(rowIds[i], View.VISIBLE)
                    views.setTextViewText(rowIds[i], text)
                    views.setTextColor(
                        rowIds[i],
                        when {
                            !hasDelta -> Color.parseColor("#1F2937")
                            delta >= 0 -> Color.parseColor("#064635")
                            else -> Color.parseColor("#B91C1C")
                        }
                    )
                }
            }

            views.setOnClickPendingIntent(
                R.id.widget_root,
                MyMoneyWidgetHelpers.launchIntent(context, "mymoney://markets")
            )
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
