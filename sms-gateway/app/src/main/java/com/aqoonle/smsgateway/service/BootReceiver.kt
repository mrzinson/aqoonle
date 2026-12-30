package com.aqoonle.smsgateway.service

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import com.aqoonle.smsgateway.data.GatewayPrefs

class BootReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        if (action != Intent.ACTION_BOOT_COMPLETED && action != Intent.ACTION_MY_PACKAGE_REPLACED) {
            return
        }
        val prefs = GatewayPrefs(context)
        if (!prefs.gatewayEnabled || !prefs.hasCredentials()) return

        RetryWorker.schedulePeriodicSafetyNet(context)
        RetryWorker.enqueueImmediateRetry(context)
        // Android 15 restricts BOOT_COMPLETED dataSync FGS starts; try safely without crashing
        runCatching { GatewayService.start(context) }
    }
}
