package com.aqoonle.smsgateway.service

import android.app.Notification
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import com.aqoonle.smsgateway.AqoonleGatewayApp
import com.aqoonle.smsgateway.R
import com.aqoonle.smsgateway.data.GatewayPrefs
import com.aqoonle.smsgateway.data.SmsQueueDb
import com.aqoonle.smsgateway.ui.MainActivity

class GatewayService : Service() {

    private val handler = Handler(Looper.getMainLooper())
    private var tickCount = 0L

    private val tickRunnable = object : Runnable {
        override fun run() {
            val prefs = GatewayPrefs(applicationContext)
            if (!prefs.gatewayEnabled) {
                stopSelf()
                return
            }
            QueueDispatcher.executeAsync {
                val flushed = QueueDispatcher.flushPending(applicationContext)
                if (!flushed) {
                    RetryWorker.enqueueImmediateRetry(applicationContext)
                }
                if (tickCount % 15L == 0L) {
                    QueueDispatcher.sendHeartbeat(applicationContext)
                }
                tickCount++
            }
            handler.postDelayed(this, 60_000L)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val prefs = GatewayPrefs(applicationContext)
        if (!prefs.gatewayEnabled) {
            stopSelf()
            return START_NOT_STICKY
        }

        val notif = buildNotification(applicationContext)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIF_ID,
                notif,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC,
            )
        } else {
            startForeground(NOTIF_ID, notif)
        }

        handler.removeCallbacks(tickRunnable)
        handler.post(tickRunnable)
        RetryWorker.schedulePeriodicSafetyNet(applicationContext)
        return START_STICKY
    }

    override fun onDestroy() {
        handler.removeCallbacks(tickRunnable)
        super.onDestroy()
    }

    companion object {
        const val NOTIF_ID = 4102

        fun start(context: Context) {
            val intent = Intent(context.applicationContext, GatewayService::class.java)
            ContextCompat.startForegroundService(context.applicationContext, intent)
        }

        fun stop(context: Context) {
            context.applicationContext.stopService(
                Intent(context.applicationContext, GatewayService::class.java)
            )
        }

        fun refreshNotificationIfRunning(context: Context) {
            if (!GatewayPrefs(context).gatewayEnabled) return
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.notify(NOTIF_ID, buildNotification(context))
        }

        private fun buildNotification(context: Context): Notification {
            val db = SmsQueueDb.get(context)
            val pending = db.countPending()
            val sent = db.countSent()
            val statusText = if (pending > 0) {
                "Active • $pending queued for retry • $sent delivered"
            } else {
                "Active • Listening for Zaad / eDahab • $sent delivered"
            }
            val openIntent = PendingIntent.getActivity(
                context,
                0,
                Intent(context, MainActivity::class.java),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            return NotificationCompat.Builder(context, AqoonleGatewayApp.CHANNEL_ID)
                .setSmallIcon(R.drawable.ic_notification)
                .setContentTitle("Aqoonle Pay Gateway")
                .setContentText(statusText)
                .setOngoing(true)
                .setSilent(true)
                .setContentIntent(openIntent)
                .build()
        }
    }
}
