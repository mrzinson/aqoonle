package com.aqoonle.smsgateway.service

import android.content.Context
import androidx.work.BackoffPolicy
import androidx.work.Constraints
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import com.aqoonle.smsgateway.data.GatewayPrefs
import java.util.concurrent.TimeUnit

class RetryWorker(
    appContext: Context,
    params: WorkerParameters,
) : Worker(appContext, params) {

    override fun doWork(): Result {
        val prefs = GatewayPrefs(applicationContext)
        if (!prefs.hasCredentials()) return Result.success()

        val allFlushed = QueueDispatcher.flushPending(applicationContext)
        if (prefs.gatewayEnabled) {
            QueueDispatcher.sendHeartbeat(applicationContext)
        }
        return if (allFlushed) Result.success() else Result.retry()
    }

    companion object {
        private const val UNIQUE_RETRY_WORK = "aqoonle_sms_retry_flush"
        private const val UNIQUE_HEARTBEAT_WORK = "aqoonle_sms_periodic_heartbeat"

        fun enqueueImmediateRetry(context: Context) {
            val constraints = Constraints.Builder()
                .setRequiredNetworkType(NetworkType.CONNECTED)
                .build()

            val request = OneTimeWorkRequestBuilder<RetryWorker>()
                .setConstraints(constraints)
                .setBackoffCriteria(BackoffPolicy.EXPONENTIAL, 15, TimeUnit.SECONDS)
                .build()

            WorkManager.getInstance(context.applicationContext).enqueueUniqueWork(
                UNIQUE_RETRY_WORK,
                ExistingWorkPolicy.REPLACE,
                request,
            )
        }

        fun schedulePeriodicSafetyNet(context: Context) {
            val constraints = Constraints.Builder()
                .setRequiredNetworkType(NetworkType.CONNECTED)
                .build()

            val periodic = PeriodicWorkRequestBuilder<RetryWorker>(15, TimeUnit.MINUTES)
                .setConstraints(constraints)
                .build()

            WorkManager.getInstance(context.applicationContext).enqueueUniquePeriodicWork(
                UNIQUE_HEARTBEAT_WORK,
                ExistingPeriodicWorkPolicy.KEEP,
                periodic,
            )
        }
    }
}
