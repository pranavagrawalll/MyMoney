package com.example.mymoney

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.graphics.Color
import android.view.View
import android.widget.RemoteViews

class RecentTransactionsWidgetProvider : AppWidgetProvider() {
    private val rowIds = intArrayOf(
        R.id.tv_tx_row_1,
        R.id.tv_tx_row_2,
        R.id.tv_tx_row_3,
        R.id.tv_tx_row_4
    )

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val snapshot = MyMoneyWidgetHelpers.loadSnapshot(context)
        val hideBalance = MyMoneyWidgetHelpers.isHidden(context)
        val symbol = snapshot?.optString("currencySymbol", "₹") ?: "₹"
        val txs = snapshot?.optJSONArray("recentTransactions")

        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_recent_transactions)
            if (txs == null || txs.length() == 0) {
                views.setViewVisibility(rowIds[0], View.VISIBLE)
                views.setTextViewText(rowIds[0], "No recent transactions yet")
                views.setTextColor(rowIds[0], Color.parseColor("#596579"))
                for (i in 1 until rowIds.size) {
                    views.setViewVisibility(rowIds[i], View.GONE)
                }
            } else {
                for (i in rowIds.indices) {
                    val obj = if (i < txs.length()) txs.optJSONObject(i) else null
                    if (obj == null) {
                        views.setViewVisibility(rowIds[i], View.GONE)
                        continue
                    }
                    val title = obj.optString("title", "Entry")
                    val category = obj.optString("category", "")
                    val amount = obj.optDouble("amount", 0.0)
                    val isIncome = obj.optBoolean("isIncome", false)
                    val isTransfer = obj.optBoolean("isTransfer", false)
                    val prefix = when {
                        isTransfer -> ""
                        isIncome -> "+"
                        else -> "-"
                    }
                    val amountText = if (hideBalance) {
                        MyMoneyWidgetHelpers.maskMoney(symbol, 4)
                    } else {
                        "$prefix${MyMoneyWidgetHelpers.formatMoney(amount, symbol, decimals = false)}"
                    }
                    val line = if (category.isNotEmpty()) {
                        "$title · $category   $amountText"
                    } else {
                        "$title   $amountText"
                    }
                    views.setViewVisibility(rowIds[i], View.VISIBLE)
                    views.setTextViewText(rowIds[i], line)
                    views.setTextColor(
                        rowIds[i],
                        when {
                            isTransfer -> Color.parseColor("#374151")
                            isIncome -> Color.parseColor("#064635")
                            else -> Color.parseColor("#B91C1C")
                        }
                    )
                }
            }

            views.setOnClickPendingIntent(
                R.id.btn_quick_add,
                MyMoneyWidgetHelpers.launchIntent(context, "mymoney://add?type=expense")
            )
            views.setOnClickPendingIntent(
                R.id.widget_root,
                MyMoneyWidgetHelpers.launchIntent(context, "mymoney://analytics")
            )
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
