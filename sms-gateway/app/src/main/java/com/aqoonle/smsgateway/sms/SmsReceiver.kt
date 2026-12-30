package com.aqoonle.smsgateway.sms

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Telephony
import com.aqoonle.smsgateway.data.GatewayPrefs
import com.aqoonle.smsgateway.data.SmsQueueDb
import com.aqoonle.smsgateway.service.QueueDispatcher
import com.aqoonle.smsgateway.service.RetryWorker
import java.time.Instant
import java.time.ZoneOffset
import java.time.format.DateTimeFormatter

class SmsReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return

        val prefs = GatewayPrefs(context)
        if (!prefs.gatewayEnabled || !prefs.hasCredentials()) return

        val parts = Telephony.Sms.Intents.getMessagesFromIntent(intent)
        if (parts.isNullOrEmpty()) return

        // Concatenate multi-part SMS fragments per sender in order
        val grouped = LinkedHashMap<String, StringBuilder>()
        var oldestTsMs = Long.MAX_VALUE
        for (msg in parts) {
            val addr = msg.displayOriginatingAddress ?: msg.originatingAddress ?: ""
            val bodyPart = msg.displayMessageBody ?: msg.messageBody ?: ""
            grouped.getOrPut(addr) { StringBuilder() }.append(bodyPart)
            if (msg.timestampMillis > 0 && msg.timestampMillis < oldestTsMs) {
                oldestTsMs = msg.timestampMillis
            }
        }

        val tsMs = if (oldestTsMs == Long.MAX_VALUE) System.currentTimeMillis() else oldestTsMs
        val receivedAtIso = DateTimeFormatter.ISO_INSTANT.format(
            Instant.ofEpochMilli(tsMs).atOffset(ZoneOffset.UTC)
        )

        val db = SmsQueueDb.get(context)
        var enqueuedAny = false
        for ((sender, bodyBuf) in grouped) {
            val fullBody = bodyBuf.toString().trim()
            if (!SmsFilter.isPaymentSms(sender, fullBody, prefs.mobileMoneyOnly)) {
                continue
            }
            val rowId = db.enqueue(sender = sender, message = fullBody, receivedAtIso = receivedAtIso)
            if (rowId != null) {
                enqueuedAny = true
            }
        }

        if (!enqueuedAny) return

        val pendingResult = goAsync()
        val appCtx = context.applicationContext
        QueueDispatcher.executeAsync {
            try {
                val allOk = QueueDispatcher.flushPending(appCtx)
                if (!allOk) {
                    RetryWorker.enqueueImmediateRetry(appCtx)
                }
            } finally {
                pendingResult.finish()
            }
        }
    }
}
