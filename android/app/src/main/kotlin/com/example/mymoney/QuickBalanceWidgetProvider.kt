package com.example.mymoney

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.widget.RemoteViews
import org.json.JSONObject

class QuickBalanceWidgetProvider : AppWidgetProvider() {
    companion object {
        const val ACTION_TOGGLE_HIDE_BALANCE = "com.example.mymoney.ACTION_TOGGLE_HIDE_BALANCE"
        private const val PREF_CUSTOMIZATION = "mymoney_widget_customization"
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_TOGGLE_HIDE_BALANCE) {
            val prefs = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
            val raw = prefs.getString(PREF_CUSTOMIZATION, null)
            val json = try {
                if (raw != null) JSONObject(raw) else JSONObject()
            } catch (_: Exception) {
                JSONObject()
            }
            json.put("hideBalance", !json.optBoolean("hideBalance", false))
            prefs.edit().putString(PREF_CUSTOMIZATION, json.toString()).apply()

            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                android.content.ComponentName(context, QuickBalanceWidgetProvider::class.java)
            )
            onUpdate(context, manager, ids)
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val snapshot = MyMoneyWidgetHelpers.loadSnapshot(context)
        val balance = snapshot?.optDouble("totalBalance", 0.0) ?: 0.0
        val symbol = snapshot?.optString("currencySymbol", "₹") ?: "₹"

        val prefs = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
        val customRaw = prefs.getString(PREF_CUSTOMIZATION, null)
        val custom = try {
            if (customRaw != null) JSONObject(customRaw) else null
        } catch (_: Exception) {
            null
        }
        val hideBalance = custom?.optBoolean("hideBalance", false) ?: false
        val themeId = custom?.optString("themeId", "emerald") ?: "emerald"
        val bgColor = when (themeId) {
            "midnight" -> Color.parseColor("#0F172A")
            "minimal_white" -> Color.parseColor("#F8FAFC")
            "amber" -> Color.parseColor("#92400E")
            "ocean" -> Color.parseColor("#0C4A6E")
            else -> Color.parseColor("#064635")
        }

        val toggleIntent = Intent(context, QuickBalanceWidgetProvider::class.java).apply {
            action = ACTION_TOGGLE_HIDE_BALANCE
        }
        val togglePending = PendingIntent.getBroadcast(
            context,
            901,
            toggleIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_quick_balance).apply {
                setInt(R.id.widget_root, "setBackgroundColor", bgColor)
                setTextViewText(
                    R.id.tv_total_balance,
                    if (hideBalance) "••••••"
                    else MyMoneyWidgetHelpers.formatMoney(balance, symbol, decimals = true)
                )
                setOnClickPendingIntent(R.id.tv_total_balance, togglePending)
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
