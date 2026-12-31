package com.example.mymoney

import android.Manifest
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.BitmapFactory
import android.net.Uri
import android.os.Build
import android.provider.ContactsContract
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val METHOD_CHANNEL = "mymoney/tx_detector"
        private const val EVENT_CHANNEL = "mymoney/tx_detector_events"
        private const val OCR_CHANNEL = "mymoney/ocr"
        private const val PERMISSIONS_CHANNEL = "mymoney/permissions"
        private const val WIDGETS_CHANNEL = "mymoney/widgets"
        private const val REQ_SMS_PERMISSIONS = 4109
        private const val REQ_RUNTIME_PERMISSION = 4110
    }

    private var pendingPermissionResult: MethodChannel.Result? = null
    private var pendingRuntimePermissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    TxDetectionStore.eventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    TxDetectionStore.eventSink = null
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getPermissionStatus" -> {
                        result.success(
                            mapOf(
                                "smsGranted" to hasSmsPermissions(),
                                "notificationAccessGranted" to hasNotificationListenerAccess()
                            )
                        )
                    }

                    "requestSmsPermission" -> {
                        if (hasSmsPermissions()) {
                            result.success(true)
                        } else {
                            pendingPermissionResult = result
                            ActivityCompat.requestPermissions(
                                this,
                                arrayOf(
                                    Manifest.permission.RECEIVE_SMS,
                                    Manifest.permission.READ_SMS
                                ),
                                REQ_SMS_PERMISSIONS
                            )
                        }
                    }

                    "openNotificationListenerSettings" -> {
                        val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(true)
                    }

                    "drainPendingEvents" -> {
                        result.success(TxDetectionStore.drain(applicationContext))
                    }

                    "setDetectionEnabled" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: true
                        TxDetectionStore.setEnabled(applicationContext, enabled)
                        result.success(true)
                    }

                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, OCR_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "recognizeText") {
                    val bytes = call.argument<ByteArray>("bytes")
                    if (bytes == null || bytes.isEmpty()) {
                        result.error("INVALID_BYTES", "Missing image bytes for OCR.", null)
                        return@setMethodCallHandler
                    }
                    try {
                        val bitmap = BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
                        if (bitmap == null) {
                            result.error("DECODE_FAILED", "Could not decode receipt image.", null)
                            return@setMethodCallHandler
                        }
                        val image = InputImage.fromBitmap(bitmap, 0)
                        val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
                        recognizer.process(image)
                            .addOnSuccessListener { visionText ->
                                result.success(visionText.text)
                            }
                            .addOnFailureListener { error ->
                                result.error(
                                    "OCR_FAILED",
                                    error.localizedMessage ?: "Text recognition failed.",
                                    null
                                )
                            }
                    } catch (e: Exception) {
                        result.error("OCR_EXCEPTION", e.localizedMessage, null)
                    }
                } else {
                    result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PERMISSIONS_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestOverlay" -> {
                        if (Settings.canDrawOverlays(this)) {
                            result.success(true)
                        } else {
                            val intent = Intent(
                                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                Uri.parse("package:$packageName")
                            )
                            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(intent)
                            result.success(false)
                        }
                    }

                    "request" -> {
                        val permName = call.argument<String>("permission")
                        val androidPerm = when (permName) {
                            "notifications" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                                Manifest.permission.POST_NOTIFICATIONS
                            } else {
                                null
                            }
                            "camera" -> Manifest.permission.CAMERA
                            "location" -> Manifest.permission.ACCESS_COARSE_LOCATION
                            "contacts" -> Manifest.permission.READ_CONTACTS
                            else -> null
                        }
                        if (androidPerm == null) {
                            result.success(permName == "notifications")
                            return@setMethodCallHandler
                        }
                        if (ContextCompat.checkSelfPermission(this, androidPerm) == PackageManager.PERMISSION_GRANTED) {
                            result.success(true)
                        } else if (pendingRuntimePermissionResult != null) {
                            result.success(false)
                        } else {
                            pendingRuntimePermissionResult = result
                            ActivityCompat.requestPermissions(
                                this,
                                arrayOf(androidPerm),
                                REQ_RUNTIME_PERMISSION
                            )
                        }
                    }

                    "readContacts" -> {
                        if (ContextCompat.checkSelfPermission(
                                this,
                                Manifest.permission.READ_CONTACTS
                            ) != PackageManager.PERMISSION_GRANTED
                        ) {
                            result.success(emptyList<Map<String, String>>())
                            return@setMethodCallHandler
                        }
                        readDeviceContactsAsync(result)
                    }

                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WIDGETS_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isRequestPinSupported" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            val manager = AppWidgetManager.getInstance(this)
                            result.success(manager.isRequestPinAppWidgetSupported)
                        } else {
                            result.success(false)
                        }
                    }

                    "requestPinWidget" -> {
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        val widgetKey = call.argument<String>("widget") ?: "quick_balance"
                        val providerClass = when (widgetKey) {
                            "monthly_summary" -> MonthlySummaryWidgetProvider::class.java
                            "market_rates" -> MarketRatesWidgetProvider::class.java
                            "recent_transactions" -> RecentTransactionsWidgetProvider::class.java
                            else -> QuickBalanceWidgetProvider::class.java
                        }
                        val manager = AppWidgetManager.getInstance(this)
                        if (!manager.isRequestPinAppWidgetSupported) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        val provider = ComponentName(this, providerClass)
                        val requested = manager.requestPinAppWidget(provider, null, null)
                        result.success(requested)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        when (requestCode) {
            REQ_SMS_PERMISSIONS -> {
                val granted = grantResults.isNotEmpty() &&
                    grantResults.all { it == PackageManager.PERMISSION_GRANTED }
                pendingPermissionResult?.success(granted)
                pendingPermissionResult = null
            }

            REQ_RUNTIME_PERMISSION -> {
                val granted = grantResults.isNotEmpty() &&
                    grantResults.all { it == PackageManager.PERMISSION_GRANTED }
                pendingRuntimePermissionResult?.success(granted)
                pendingRuntimePermissionResult = null
            }
        }
    }

    private fun hasSmsPermissions(): Boolean {
        val receive = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.RECEIVE_SMS
        ) == PackageManager.PERMISSION_GRANTED
        val read = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.READ_SMS
        ) == PackageManager.PERMISSION_GRANTED
        return receive && read
    }

    private fun readDeviceContactsAsync(result: MethodChannel.Result) {
        val resolver = applicationContext.contentResolver
        Thread {
            val contactsById = LinkedHashMap<Long, MutableMap<String, String>>()
            val maxContacts = 2000
            try {
                val projection = arrayOf(
                    ContactsContract.Data.CONTACT_ID,
                    ContactsContract.Data.DISPLAY_NAME_PRIMARY,
                    ContactsContract.Data.MIMETYPE,
                    ContactsContract.Data.DATA1
                )
                val selection = "${ContactsContract.Data.MIMETYPE} IN (?, ?)"
                val selectionArgs = arrayOf(
                    ContactsContract.CommonDataKinds.Phone.CONTENT_ITEM_TYPE,
                    ContactsContract.CommonDataKinds.Email.CONTENT_ITEM_TYPE
                )
                val sortOrder = "${ContactsContract.Data.DISPLAY_NAME_PRIMARY} COLLATE NOCASE ASC"

                resolver.query(
                    ContactsContract.Data.CONTENT_URI,
                    projection,
                    selection,
                    selectionArgs,
                    sortOrder
                )?.use { cursor ->
                    val idCol = cursor.getColumnIndex(ContactsContract.Data.CONTACT_ID)
                    val nameCol = cursor.getColumnIndex(ContactsContract.Data.DISPLAY_NAME_PRIMARY)
                    val mimeCol = cursor.getColumnIndex(ContactsContract.Data.MIMETYPE)
                    val dataCol = cursor.getColumnIndex(ContactsContract.Data.DATA1)
                    if (idCol < 0 || nameCol < 0 || mimeCol < 0 || dataCol < 0) {
                        return@use
                    }

                    while (cursor.moveToNext()) {
                        val contactId = cursor.getLong(idCol)
                        val existing = contactsById[contactId]
                        if (existing == null && contactsById.size >= maxContacts) {
                            continue
                        }
                        val displayName = cursor.getString(nameCol)?.trim().orEmpty()
                        val mimeType = cursor.getString(mimeCol).orEmpty()
                        val value = cursor.getString(dataCol)?.trim().orEmpty()
                        if (value.isEmpty()) continue

                        val entry = existing ?: mutableMapOf<String, String>().also {
                            contactsById[contactId] = it
                        }
                        if (displayName.isNotEmpty() && !entry.containsKey("name")) {
                            entry["name"] = displayName
                        }
                        when (mimeType) {
                            ContactsContract.CommonDataKinds.Phone.CONTENT_ITEM_TYPE -> {
                                if (!entry.containsKey("phone")) {
                                    entry["phone"] = value
                                }
                            }
                            ContactsContract.CommonDataKinds.Email.CONTENT_ITEM_TYPE -> {
                                if (!entry.containsKey("email")) {
                                    entry["email"] = value
                                }
                            }
                        }
                    }
                }
            } catch (_: SecurityException) {
                contactsById.clear()
            } catch (_: Exception) {
                contactsById.clear()
            }

            val payload = contactsById.values.filter {
                !it["phone"].isNullOrEmpty() || !it["email"].isNullOrEmpty()
            }.map { it.toMap() }
            runOnUiThread {
                if (!isFinishing && !isDestroyed) {
                    result.success(payload)
                }
            }
        }.start()
    }

    private fun hasNotificationListenerAccess(): Boolean {
        val cn = ComponentName(this, TransactionNotificationListenerService::class.java)
        val flat = Settings.Secure.getString(contentResolver, "enabled_notification_listeners")
            ?: return false
        return flat.contains(cn.flattenToString())
    }
}
