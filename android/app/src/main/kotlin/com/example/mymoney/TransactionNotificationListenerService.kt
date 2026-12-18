package com.example.mymoney

import android.app.Notification
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

class TransactionNotificationListenerService : NotificationListenerService() {
    companion object {
        private val WATCHED_PACKAGES = setOf(
            "com.google.android.apps.nbu.paisa.user", // GPay
            "com.phonepe.app", // PhonePe
            "net.one97.paytm", // Paytm
            "in.org.npci.upiapp", // BHIM
            "com.whatsapp" // WhatsApp Pay alerts
        )
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return
        if (!TxDetectionStore.isEnabled(applicationContext)) return

        val pkg = sbn.packageName ?: return
        if (pkg !in WATCHED_PACKAGES) return

        val extras = sbn.notification?.extras ?: return
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()?.trim() ?: ""
        val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()?.trim() ?: ""
        val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()?.trim() ?: ""
        val body = if (bigText.isNotEmpty()) bigText else text
        val combined = "$title $body".trim()

        if (combined.isNotEmpty()) {
            TxDetectionStore.enqueue(
                context = applicationContext,
                sourcePackage = pkg,
                text = combined,
                timestampMillis = sbn.postTime
            )
        }
    }
}
