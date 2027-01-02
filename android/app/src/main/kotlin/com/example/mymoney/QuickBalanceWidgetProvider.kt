package com.example.mymoney

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews

class QuickBalanceWidgetProvider : AppWidgetProvider() {
    companion object {
        const val ACTION_TOGGLE_HIDE_BALANCE = "com.example.mymoney.ACTION_TOGGLE_HIDE_BALANCE"
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_TOGGLE_HIDE_BALANCE) {
            MyMoneyWidgetHelpers.toggleHidden(context)

            val manager = AppWidgetManager.getInstance(context)
            // Refresh all MyMoney widgets so the eye toggle state stays synchronized.
            val quickIds = manager.getAppWidgetIds(
                ComponentName(context, QuickBalanceWidgetProvider::class.java)
            )
            onUpdate(context, manager, quickIds)

            val monthlyIds = manager.getAppWidgetIds(
                ComponentName(context, MonthlySummaryWidgetProvider::class.java)
            )
            if (monthlyIds.isNotEmpty()) {
                MonthlySummaryWidgetProvider().onUpdate(context, manager, monthlyIds)
            }

            val recentIds = manager.getAppWidgetIds(
                ComponentName(context, RecentTransactionsWidgetProvider::class.java)
            )
            if (recentIds.isNotEmpty()) {
                RecentTransactionsWidgetProvider().onUpdate(context, manager, recentIds)
            }
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        updateSingleWidget(context, appWidgetManager, appWidgetId, newOptions)
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (widgetId in appWidgetIds) {
            val options = appWidgetManager.getAppWidgetOptions(widgetId)
            updateSingleWidget(context, appWidgetManager, widgetId, options)
        }
    }

    private fun updateSingleWidget(
        context: Context,
        appWidgetManager: AppWidgetManager,
        widgetId: Int,
        options: Bundle?
    ) {
        val snapshot = MyMoneyWidgetHelpers.loadSnapshot(context)
        val balance = snapshot?.optDouble("totalBalance", 0.0) ?: 0.0
        val upiBalance = snapshot?.optDouble("upiBalance", 0.0) ?: 0.0
        val cashBalance = snapshot?.optDouble("cashBalance", 0.0) ?: 0.0
        val cardBalance = snapshot?.optDouble("cardBalance", 0.0) ?: 0.0
        val todayIncome = snapshot?.optDouble("todayIncome", 0.0) ?: 0.0
        val todayExpense = snapshot?.optDouble("todayExpense", 0.0) ?: 0.0
        val monthlyIncome = snapshot?.optDouble("monthlyIncome", 0.0) ?: 0.0
        val monthlyExpense = snapshot?.optDouble("monthlyExpense", 0.0) ?: 0.0
        val symbol = snapshot?.optString("currencySymbol", "₹") ?: "₹"
        val recentArray = snapshot?.optJSONArray("recentTransactions")

        val custom = MyMoneyWidgetHelpers.loadCustomization(context)
        val hideBalance = MyMoneyWidgetHelpers.isHidden(context)
        val showQuickActions = custom.optBoolean("showQuickActions", true)
        val themeId = custom.optString("themeId", "emerald")
        val isLight = themeId == "minimal_white"
        val bgColor = when (themeId) {
            "midnight" -> Color.parseColor("#0F172A")
            "minimal_white" -> Color.parseColor("#F8FAFC")
            "amber" -> Color.parseColor("#92400E")
            "ocean" -> Color.parseColor("#0C4A6E")
            else -> Color.parseColor("#064635")
        }
        val fgColor = if (isLight) Color.parseColor("#064635") else Color.WHITE
        val fgMuted = if (isLight) Color.parseColor("#475569") else Color.parseColor("#CCFFFFFF")
        val fgSubtle = if (isLight) Color.parseColor("#64748B") else Color.parseColor("#99FFFFFF")
        val pillBgRes = if (isLight) R.drawable.widget_btn_light_pill else R.drawable.widget_btn_emerald_light

        val minWidth = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 180) ?: 180
        val minHeight = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 110) ?: 110

        // Progressive responsive layout tiers (no shrinking/overlapping on resize):
        // - Small (compact): Total Balance + Eye toggle + Quick "+" add icon
        // - Medium: Small + UPI / Cash / Card row (+ quick action strip if tall enough)
        // - Large: Medium + Today/Monthly summary + compact recent transaction status
        val isMedium = minWidth >= 190 && minHeight >= 95
        val showQuickRow = showQuickActions && minWidth >= 200 && minHeight >= 130
        val isLarge = minWidth >= 220 && minHeight >= 175

        val toggleIntent = Intent(context, QuickBalanceWidgetProvider::class.java).apply {
            action = ACTION_TOGGLE_HIDE_BALANCE
        }
        val togglePending = PendingIntent.getBroadcast(
            context,
            901,
            toggleIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val views = RemoteViews(context.packageName, R.layout.widget_quick_balance).apply {
            setInt(R.id.widget_root, "setBackgroundColor", bgColor)

            // Header colors & eye icon state
            setTextColor(R.id.tv_widget_title, fgMuted)
            setTextColor(R.id.tv_total_balance, fgColor)
            setTextColor(R.id.tv_updated_hint, fgSubtle)
            setTextColor(R.id.btn_header_add, fgColor)
            setImageViewResource(
                R.id.btn_toggle_hide,
                if (hideBalance) R.drawable.ic_widget_eye_off else R.drawable.ic_widget_eye
            )
            setInt(R.id.btn_toggle_hide, "setColorFilter", fgColor)
            setInt(R.id.btn_toggle_hide, "setBackgroundResource", pillBgRes)
            setInt(R.id.btn_header_add, "setBackgroundResource", pillBgRes)

            // Main balance (cleanly masked as ₹••••• when hidden)
            setTextViewText(
                R.id.tv_total_balance,
                MyMoneyWidgetHelpers.formatOrMask(balance, hideBalance, symbol, decimals = true, maskLength = 5)
            )
            setOnClickPendingIntent(R.id.btn_toggle_hide, togglePending)
            setOnClickPendingIntent(R.id.tv_total_balance, togglePending)
            setOnClickPendingIntent(
                R.id.btn_header_add,
                MyMoneyWidgetHelpers.launchIntent(context, "mymoney://add?type=expense")
            )

            // Breakdown row (UPI / Cash / Card)
            setViewVisibility(R.id.ll_account_breakdown, if (isMedium) View.VISIBLE else View.GONE)
            if (isMedium) {
                setTextViewText(
                    R.id.tv_upi_value,
                    MyMoneyWidgetHelpers.formatOrMask(upiBalance, hideBalance, symbol, decimals = false, maskLength = 4)
                )
                setTextViewText(
                    R.id.tv_cash_value,
                    MyMoneyWidgetHelpers.formatOrMask(cashBalance, hideBalance, symbol, decimals = false, maskLength = 4)
                )
                setTextViewText(
                    R.id.tv_card_value,
                    MyMoneyWidgetHelpers.formatOrMask(cardBalance, hideBalance, symbol, decimals = false, maskLength = 4)
                )
                setTextColor(R.id.tv_upi_label, fgSubtle)
                setTextColor(R.id.tv_cash_label, fgSubtle)
                setTextColor(R.id.tv_card_label, fgSubtle)
                setTextColor(R.id.tv_upi_value, fgColor)
                setTextColor(R.id.tv_cash_value, fgColor)
                setTextColor(R.id.tv_card_value, fgColor)
                setInt(R.id.pill_upi, "setBackgroundResource", pillBgRes)
                setInt(R.id.pill_cash, "setBackgroundResource", pillBgRes)
                setInt(R.id.pill_card, "setBackgroundResource", pillBgRes)
            }

            // Large tier summary + compact recent status
            setViewVisibility(R.id.ll_summary_section, if (isLarge) View.VISIBLE else View.GONE)
            if (isLarge) {
                val todayInStr = MyMoneyWidgetHelpers.formatOrMask(todayIncome, hideBalance, symbol, decimals = false, maskLength = 4)
                val todayExpStr = MyMoneyWidgetHelpers.formatOrMask(todayExpense, hideBalance, symbol, decimals = false, maskLength = 4)
                val monthInStr = MyMoneyWidgetHelpers.formatOrMask(monthlyIncome, hideBalance, symbol, decimals = false, maskLength = 4)
                val monthExpStr = MyMoneyWidgetHelpers.formatOrMask(monthlyExpense, hideBalance, symbol, decimals = false, maskLength = 4)

                setTextViewText(R.id.tv_today_summary, "Today: +$todayInStr  •  -$todayExpStr")
                setTextViewText(R.id.tv_monthly_summary_row, "Month: +$monthInStr  •  -$monthExpStr")
                setTextColor(R.id.tv_today_summary, fgColor)
                setTextColor(R.id.tv_monthly_summary_row, fgMuted)

                val latest = recentArray?.optJSONObject(0)
                val recentText = if (latest == null) {
                    "Recent: No entries yet"
                } else {
                    val title = latest.optString("title", "Entry")
                    val amt = latest.optDouble("amount", 0.0)
                    val prefix = if (latest.optBoolean("isTransfer", false)) "" else if (latest.optBoolean("isIncome", false)) "+" else "-"
                    val amtStr = MyMoneyWidgetHelpers.formatOrMask(amt, hideBalance, symbol, decimals = false, maskLength = 4)
                    "Recent: $title  $prefix$amtStr"
                }
                setTextViewText(R.id.tv_recent_status, recentText)
                setTextColor(R.id.tv_recent_status, fgMuted)
            }

            // Quick action strip
            setViewVisibility(R.id.ll_quick_actions, if (showQuickRow) View.VISIBLE else View.GONE)
            setTextColor(R.id.btn_add_expense, fgColor)
            setTextColor(R.id.btn_add_income, fgColor)
            setTextColor(R.id.btn_calculator, fgColor)
            setInt(R.id.btn_add_expense, "setBackgroundResource", pillBgRes)
            setInt(R.id.btn_add_income, "setBackgroundResource", pillBgRes)
            setInt(R.id.btn_calculator, "setBackgroundResource", pillBgRes)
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
