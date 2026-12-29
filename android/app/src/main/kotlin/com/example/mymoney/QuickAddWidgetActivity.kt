package com.example.mymoney

import android.app.Activity
import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.text.InputType
import android.view.Gravity
import android.view.ViewGroup
import android.view.WindowManager
import android.widget.Button
import android.widget.EditText
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import android.widget.Toast
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

/**
 * Translucent floating Quick-Log Activity launched directly from Home Screen
 * widget buttons (`addExpense` / `addIncome`).
 *
 * Lets the user record a quick transaction (e.g. ₹10 on UPI) right over the
 * home screen WITHOUT launching MainActivity or redirecting to Login.
 * Writes directly to the shared HomeWidget queue so Flutter commits it
 * atomically into SQLite and syncs silently when opened.
 */
class QuickAddWidgetActivity : Activity() {

    private var isIncome = false
    private var isTransfer = false
    private var selectedMethod = "UPI"
    private var transferFrom = "UPI"
    private var transferTo = "Cash"
    private val emerald = Color.parseColor("#064635")
    private val emeraldLight = Color.parseColor("#E6F2EE")
    private val muted = Color.parseColor("#596579")

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val uri = intent?.data
        val typeParam = uri?.getQueryParameter("type")?.lowercase(Locale.ROOT)
        isTransfer = typeParam == "transfer"
        isIncome = typeParam == "income"

        window?.setLayout(
            ViewGroup.LayoutParams.MATCH_PARENT,
            ViewGroup.LayoutParams.MATCH_PARENT
        )
        window?.setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE)

        val backdrop = FrameLayout(this).apply {
            setBackgroundColor(Color.argb(120, 0, 0, 0))
            setOnClickListener { finish() }
        }

        val card = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(44, 40, 44, 38)
            background = GradientDrawable().apply {
                setColor(Color.WHITE)
                cornerRadius = 42f
            }
            isClickable = true
            isFocusable = true
        }

        val lpCard = FrameLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT,
            ViewGroup.LayoutParams.WRAP_CONTENT,
            Gravity.CENTER
        ).apply {
            setMargins(44, 24, 44, 24)
        }

        // Header
        val title = TextView(this).apply {
            text = when {
                isTransfer -> "MyMoney • Quick Transfer"
                isIncome -> "MyMoney • Quick Income"
                else -> "MyMoney • Quick Expense"
            }
            textSize = 18f
            typeface = Typeface.DEFAULT_BOLD
            setTextColor(emerald)
        }
        val subtitle = TextView(this).apply {
            text = if (isTransfer) "Moves between accounts · Total Balance unchanged" else "Saved locally — no login required"
            textSize = 12f
            setTextColor(muted)
            setPadding(0, 4, 0, 20)
        }

        // Type toggle
        val typeRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
        }
        val btnExp = createTogglePill("Expense", !isIncome && !isTransfer)
        val btnInc = createTogglePill("Income", isIncome && !isTransfer)
        val btnTrf = createTogglePill("Transfer", isTransfer)

        fun refreshTypePills() {
            styleTogglePill(btnExp, !isIncome && !isTransfer)
            styleTogglePill(btnInc, isIncome && !isTransfer)
            styleTogglePill(btnTrf, isTransfer)
            title.text = when {
                isTransfer -> "MyMoney • Quick Transfer"
                isIncome -> "MyMoney • Quick Income"
                else -> "MyMoney • Quick Expense"
            }
            subtitle.text = if (isTransfer) {
                "Moves between accounts · Total Balance unchanged"
            } else {
                "Saved locally — no login required"
            }
        }

        btnExp.setOnClickListener {
            isTransfer = false
            isIncome = false
            refreshTypePills()
        }
        btnInc.setOnClickListener {
            isTransfer = false
            isIncome = true
            refreshTypePills()
        }
        btnTrf.setOnClickListener {
            isTransfer = true
            isIncome = false
            refreshTypePills()
        }
        typeRow.addView(btnExp, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f).apply { rightMargin = 6 })
        typeRow.addView(btnInc, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f).apply { setMargins(6, 0, 6, 0) })
        typeRow.addView(btnTrf, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f).apply { leftMargin = 6 })

        // Amount input
        val amountInput = EditText(this).apply {
            hint = "₹ Amount (e.g. 10)"
            inputType = InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_FLAG_DECIMAL
            textSize = 22f
            typeface = Typeface.DEFAULT_BOLD
            setTextColor(emerald)
            setPadding(24, 22, 24, 22)
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#F5F7F6"))
                cornerRadius = 22f
                setStroke(2, Color.parseColor("#CFDCD7"))
            }
        }

        // Quick preset chips
        val presetRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(0, 14, 0, 14)
        }
        listOf(10, 20, 50, 100, 500).forEach { amt ->
            val chip = Button(this).apply {
                text = "₹$amt"
                isAllCaps = false
                textSize = 12f
                setTextColor(emerald)
                background = GradientDrawable().apply {
                    setColor(emeraldLight)
                    cornerRadius = 24f
                }
                setPadding(12, 8, 12, 8)
                setOnClickListener { amountInput.setText(amt.toString()) }
            }
            presetRow.addView(
                chip,
                LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f).apply {
                    setMargins(4, 0, 4, 0)
                }
            )
        }

        // Channel selector
        val channelRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(0, 0, 0, 14)
        }
        val channelButtons = mutableMapOf<String, Button>()
        listOf("UPI", "Cash", "Card").forEach { method ->
            val b = createTogglePill(method, method == selectedMethod)
            b.setOnClickListener {
                selectedMethod = method
                channelButtons.forEach { (k, btn) -> styleTogglePill(btn, k == selectedMethod) }
            }
            channelButtons[method] = b
            channelRow.addView(
                b,
                LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f).apply {
                    setMargins(4, 0, 4, 0)
                }
            )
        }

        // Optional note
        val noteInput = EditText(this).apply {
            hint = "Note / Category (optional)"
            textSize = 14f
            setPadding(24, 18, 24, 18)
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#F5F7F6"))
                cornerRadius = 20f
                setStroke(2, Color.parseColor("#E0E7E4"))
            }
        }

        // Save / Cancel actions
        val actionsRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(0, 22, 0, 0)
        }
        val cancelBtn = Button(this).apply {
            text = "Cancel"
            isAllCaps = false
            setTextColor(muted)
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#EEF2F0"))
                cornerRadius = 22f
            }
            setOnClickListener { finish() }
        }
        val saveBtn = Button(this).apply {
            text = "Save"
            isAllCaps = false
            typeface = Typeface.DEFAULT_BOLD
            setTextColor(Color.WHITE)
            background = GradientDrawable().apply {
                setColor(emerald)
                cornerRadius = 22f
            }
            setOnClickListener {
                val amount = amountInput.text.toString().trim().toDoubleOrNull()
                if (amount == null || amount <= 0.0) {
                    Toast.makeText(this@QuickAddWidgetActivity, "Enter a valid amount", Toast.LENGTH_SHORT).show()
                    return@setOnClickListener
                }
                val note = noteInput.text.toString().trim()
                if (isTransfer) {
                    val toAccount = if (selectedMethod == "UPI") "Cash" else "UPI"
                    transferFrom = selectedMethod
                    transferTo = toAccount
                    saveQuickTransfer(amount, transferFrom, transferTo, note)
                    Toast.makeText(
                        this@QuickAddWidgetActivity,
                        "Transfer queued: ₹${if (amount % 1.0 == 0.0) amount.toInt() else amount} ($transferFrom → $transferTo)",
                        Toast.LENGTH_SHORT
                    ).show()
                } else {
                    saveQuickEntry(amount, isIncome, selectedMethod, note)
                    Toast.makeText(
                        this@QuickAddWidgetActivity,
                        "Saved ₹${if (amount % 1.0 == 0.0) amount.toInt() else amount} ($selectedMethod)",
                        Toast.LENGTH_SHORT
                    ).show()
                }
                finish()
            }
        }

        actionsRow.addView(cancelBtn, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f).apply { rightMargin = 10 })
        actionsRow.addView(saveBtn, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.4f).apply { leftMargin = 10 })

        card.addView(title)
        card.addView(subtitle)
        card.addView(typeRow)
        card.addView(android.view.View(this).apply { layoutParams = LinearLayout.LayoutParams(1, 18) })
        card.addView(amountInput)
        card.addView(presetRow)
        card.addView(channelRow)
        card.addView(noteInput)
        card.addView(actionsRow)

        backdrop.addView(card, lpCard)
        setContentView(backdrop)
        amountInput.requestFocus()
    }

    private fun createTogglePill(label: String, selected: Boolean): Button = Button(this).apply {
        text = label
        isAllCaps = false
        textSize = 13f
        setPadding(16, 12, 16, 12)
        styleTogglePill(this, selected)
    }

    private fun styleTogglePill(button: Button, selected: Boolean) {
        button.setTextColor(if (selected) Color.WHITE else emerald)
        button.typeface = if (selected) Typeface.DEFAULT_BOLD else Typeface.DEFAULT
        button.background = GradientDrawable().apply {
            setColor(if (selected) emerald else emeraldLight)
            cornerRadius = 22f
        }
    }

    private fun saveQuickTransfer(amount: Double, fromMethod: String, toMethod: String, note: String) {
        val prefs = HomeWidgetPlugin.getData(this)
        val queueKey = "mymoney_widget_quick_log_queue"
        val existingRaw = prefs.getString(queueKey, null)
        val queue = try {
            if (!existingRaw.isNullOrBlank()) JSONArray(existingRaw) else JSONArray()
        } catch (_: Exception) {
            JSONArray()
        }

        val isoFormat = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US).apply {
            timeZone = TimeZone.getTimeZone("UTC")
        }
        val titleText = if (note.isNotBlank()) note else "Transfer $fromMethod → $toMethod"
        val entry = JSONObject().apply {
            put("id", "wql_trf_android_${System.currentTimeMillis()}")
            put("amount", amount)
            put("isIncome", false)
            put("isTransfer", true)
            put("method", fromMethod)
            put("toMethod", toMethod)
            put("category", "Transfer")
            put("title", titleText)
            put("createdAt", isoFormat.format(Date()))
        }
        queue.put(entry)
        prefs.edit().putString(queueKey, queue.toString()).apply()

        // Transfers never change Total Balance, income, or expense totals.
        val providers = listOf(
            QuickBalanceWidgetProvider::class.java,
            MonthlySummaryWidgetProvider::class.java,
            MarketRatesWidgetProvider::class.java,
            RecentTransactionsWidgetProvider::class.java
        )
        providers.forEach { cls ->
            val refreshIntent = Intent(this, cls).apply {
                action = android.appwidget.AppWidgetManager.ACTION_APPWIDGET_UPDATE
            }
            sendBroadcast(refreshIntent)
        }
    }

    private fun saveQuickEntry(amount: Double, isIncome: Boolean, method: String, note: String) {
        val prefs = HomeWidgetPlugin.getData(this)
        val queueKey = "mymoney_widget_quick_log_queue"
        val existingRaw = prefs.getString(queueKey, null)
        val queue = try {
            if (!existingRaw.isNullOrBlank()) JSONArray(existingRaw) else JSONArray()
        } catch (_: Exception) {
            JSONArray()
        }

        val isoFormat = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US).apply {
            timeZone = TimeZone.getTimeZone("UTC")
        }
        val titleText = if (note.isNotBlank()) note else if (isIncome) "Quick Income" else "Quick Expense"
        val entry = JSONObject().apply {
            put("id", "wql_android_${System.currentTimeMillis()}")
            put("amount", amount)
            put("isIncome", isIncome)
            put("method", method)
            put("category", if (note.isNotBlank()) note else if (isIncome) "Income" else "General")
            put("title", titleText)
            put("createdAt", isoFormat.format(Date()))
        }
        queue.put(entry)
        prefs.edit().putString(queueKey, queue.toString()).apply()

        // Update cached widget snapshot balance immediately for instant feedback
        val snapKey = "mymoney_widget_snapshot"
        val snapRaw = prefs.getString(snapKey, null)
        if (!snapRaw.isNullOrBlank()) {
            try {
                val snap = JSONObject(snapRaw)
                val delta = if (isIncome) amount else -amount
                snap.put("totalBalance", snap.optDouble("totalBalance", 0.0) + delta)
                if (isIncome) {
                    snap.put("monthlyIncome", snap.optDouble("monthlyIncome", 0.0) + amount)
                } else {
                    snap.put("monthlyExpense", snap.optDouble("monthlyExpense", 0.0) + amount)
                }
                snap.put("netSavings", snap.optDouble("netSavings", 0.0) + delta)
                prefs.edit().putString(snapKey, snap.toString()).apply()
            } catch (_: Exception) {}
        }

        // Refresh all widgets right away
        val providers = listOf(
            QuickBalanceWidgetProvider::class.java,
            MonthlySummaryWidgetProvider::class.java,
            MarketRatesWidgetProvider::class.java,
            RecentTransactionsWidgetProvider::class.java
        )
        providers.forEach { cls ->
            val refreshIntent = Intent(this, cls).apply {
                action = android.appwidget.AppWidgetManager.ACTION_APPWIDGET_UPDATE
            }
            sendBroadcast(refreshIntent)
        }
    }
}
