package com.aqoonle.smsgateway.service

import android.content.Context
import com.aqoonle.smsgateway.data.GatewayPrefs
import com.aqoonle.smsgateway.data.SmsQueueDb
import com.aqoonle.smsgateway.net.WebhookClient
import java.util.concurrent.Executors

object QueueDispatcher {

    private val serialExecutor = Executors.newSingleThreadExecutor()
    private val dispatchLock = Any()

    fun executeAsync(task: () -> Unit) {
        serialExecutor.execute(task)
    }

    /**
     * Flushes all due PENDING SMS records sequentially.
     * Returns true if no pending items remain, false if any item needs retry.
     */
    fun flushPending(context: Context): Boolean {
        synchronized(dispatchLock) {
            val prefs = GatewayPrefs(context)
            if (!prefs.hasCredentials()) return false

            val db = SmsQueueDb.get(context)
            val due = db.fetchDuePending()
            if (due.isEmpty()) {
                return db.countPending() == 0
            }

            val baseUrl = prefs.serverBaseUrl
            val secret = prefs.webhookSecret
            for (item in due) {
                val res = WebhookClient.sendSms(
                    baseUrl = baseUrl,
                    secret = secret,
                    sender = item.sender,
                    message = item.message,
                    receivedAtIso = item.receivedAtIso,
                )
                if (res.ok) {
                    db.markSent(item.id, res.httpCode, res.outcome)
                } else {
                    // 403 Invalid secret shouldn't spin rapidly; normal backoff applies
                    db.markRetry(item.id, item.attempts, res.httpCode, res.message)
                }
            }
            GatewayService.refreshNotificationIfRunning(context)
            return db.countPending() == 0
        }
    }

    fun sendHeartbeat(context: Context): Boolean {
        val prefs = GatewayPrefs(context)
        if (!prefs.hasCredentials()) return false
        val res = WebhookClient.sendHeartbeat(prefs.serverBaseUrl, prefs.webhookSecret)
        prefs.lastHeartbeatStatus = if (res.ok) {
            "Connected (HTTP ${res.httpCode})"
        } else {
            "Failed: ${res.outcome}"
        }
        return res.ok
    }
}
