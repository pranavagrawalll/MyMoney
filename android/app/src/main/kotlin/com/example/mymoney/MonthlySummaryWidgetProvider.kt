package com.example.mymoney

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.widget.RemoteViews

class MonthlySummaryWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val snapshot = MyMoneyWidgetHelpers.loadSnapshot(context)
        val hideBalance = MyMoneyWidgetHelpers.isHidden(context)
        val symbol = snapshot?.optString("currencySymbol", "₹") ?: "₹"
        val income = snapshot?.optDouble("monthlyIncome", 0.0) ?: 0.0
        val expense = snapshot?.optDouble("monthlyExpense", 0.0) ?: 0.0
        val savings = snapshot?.optDouble("netSavings", income - expense) ?: 0.0
        val sparkline = MyMoneyWidgetHelpers.renderSparklineBitmap(
            snapshot?.optJSONArray("dailyExpenses7d")
        )

        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_monthly_summary).apply {
                setTextViewText(
                    R.id.tv_monthly_income,
                    MyMoneyWidgetHelpers.formatOrMask(income, hideBalance, symbol, decimals = false, maskLength = 4)
                )
                setTextViewText(
                    R.id.tv_monthly_expense,
                    MyMoneyWidgetHelpers.formatOrMask(expense, hideBalance, symbol, decimals = false, maskLength = 4)
                )
                setTextViewText(
                    R.id.tv_net_savings,
                    MyMoneyWidgetHelpers.formatOrMask(savings, hideBalance, symbol, decimals = false, maskLength = 4)
                )
                setImageViewBitmap(R.id.iv_sparkline, sparkline)
                setOnClickPendingIntent(
                    R.id.widget_root,
                    MyMoneyWidgetHelpers.launchIntent(context, "mymoney://analytics")
                )
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
