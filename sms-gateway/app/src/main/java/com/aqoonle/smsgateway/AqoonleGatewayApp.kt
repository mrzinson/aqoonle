package com.aqoonle.smsgateway

import android.app.Application
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import com.aqoonle.smsgateway.service.RetryWorker

class AqoonleGatewayApp : Application() {

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
        RetryWorker.schedulePeriodicSafetyNet(this)
    }

    private fun createNotificationChannel() {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val channel = NotificationChannel(
            CHANNEL_ID,
            getString(R.string.notif_channel_name),
            NotificationManager.IMPORTANCE_LOW,
        ).apply {
            description = getString(R.string.notif_channel_desc)
            setShowBadge(false)
        }
        nm.createNotificationChannel(channel)
    }

    companion object {
        const val CHANNEL_ID = "aqoonle_gateway_service"
    }
}
