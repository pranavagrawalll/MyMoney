package com.example.mymoney

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.widget.RemoteViews

class QuickBalanceWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val snapshot = MyMoneyWidgetHelpers.loadSnapshot(context)
        val balance = snapshot?.optDouble("totalBalance", 0.0) ?: 0.0
        val symbol = snapshot?.optString("currencySymbol", "₹") ?: "₹"

        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_quick_balance).apply {
                setTextViewText(
                    R.id.tv_total_balance,
                    MyMoneyWidgetHelpers.formatMoney(balance, symbol, decimals = true)
                )
                setOnClickPendingIntent(
                    R.id.btn_add_expense,
                    MyMoneyWidgetHelpers.launchIntent(context, "mymoney://add?type=expense")
                )
                setOnClickPendingIntent(
                    R.id.btn_add_income,
                    MyMoneyWidgetHelpers.launchIntent(context, "mymoney://add?type=income")
                )
                setOnClickPendingIntent(
                    R.id.btn_calculator,
                    MyMoneyWidgetHelpers.launchIntent(context, "mymoney://calculator")
                )
                setOnClickPendingIntent(
                    R.id.widget_root,
                    MyMoneyWidgetHelpers.launchIntent(context, "mymoney://analytics")
                )
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
