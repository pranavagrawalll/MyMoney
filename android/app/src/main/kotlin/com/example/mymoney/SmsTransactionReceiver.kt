package com.example.mymoney

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Telephony

class SmsTransactionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return
        if (!TxDetectionStore.isEnabled(context)) return

        val messages = Telephony.Sms.Intents.getMessagesFromIntent(intent) ?: return
        val fullBody = StringBuilder()
        var timestamp = System.currentTimeMillis()
        for (msg in messages) {
            msg.messageBody?.let { fullBody.append(it).append(' ') }
            if (msg.timestampMillis > 0) {
                timestamp = msg.timestampMillis
            }
        }
        val body = fullBody.toString().trim()
        if (body.isNotEmpty()) {
            TxDetectionStore.enqueue(
                context = context,
                sourcePackage = "sms",
                text = body,
                timestampMillis = timestamp
            )
        }
    }
}
