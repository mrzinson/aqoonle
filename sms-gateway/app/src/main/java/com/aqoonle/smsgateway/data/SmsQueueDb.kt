package com.aqoonle.smsgateway.data

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper

data class QueuedSms(
    val id: Long,
    val sender: String,
    val message: String,
    val receivedAtIso: String,
    val status: String,
    val attempts: Int,
    val lastHttpCode: Int,
    val lastError: String,
    val createdAtMs: Long,
    val updatedAtMs: Long,
    val nextRetryMs: Long,
)

class SmsQueueDb private constructor(context: Context) :
    SQLiteOpenHelper(context.applicationContext, DB_NAME, null, DB_VERSION) {

    override fun onCreate(db: SQLiteDatabase) {
        db.execSQL(
            """
            CREATE TABLE $TABLE_QUEUE (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                sender TEXT NOT NULL,
                message TEXT NOT NULL,
                received_at TEXT NOT NULL,
                status TEXT NOT NULL,
                attempts INTEGER NOT NULL DEFAULT 0,
                last_http_code INTEGER NOT NULL DEFAULT 0,
                last_error TEXT NOT NULL DEFAULT '',
                created_at_ms INTEGER NOT NULL,
                updated_at_ms INTEGER NOT NULL,
                next_retry_ms INTEGER NOT NULL
            )
            """.trimIndent()
        )
        db.execSQL("CREATE INDEX idx_queue_status_retry ON $TABLE_QUEUE(status, next_retry_ms)")
    }

    override fun onUpgrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) = Unit

    @Synchronized
    fun enqueue(sender: String, message: String, receivedAtIso: String): Long? {
        val now = System.currentTimeMillis()
        val db = writableDatabase
        // Avoid duplicate enqueue if Android broadcasts twice within 45 seconds
        db.rawQuery(
            "SELECT id FROM $TABLE_QUEUE WHERE sender=? AND message=? AND created_at_ms > ? LIMIT 1",
            arrayOf(sender, message, (now - 45_000L).toString())
        ).use { c ->
            if (c.moveToFirst()) return null
        }

        val values = ContentValues().apply {
            put("sender", sender)
            put("message", message)
            put("received_at", receivedAtIso)
            put("status", STATUS_PENDING)
            put("attempts", 0)
            put("last_http_code", 0)
            put("last_error", "")
            put("created_at_ms", now)
            put("updated_at_ms", now)
            put("next_retry_ms", now)
        }
        return db.insert(TABLE_QUEUE, null, values)
    }

    @Synchronized
    fun fetchDuePending(nowMs: Long = System.currentTimeMillis(), limit: Int = 25): List<QueuedSms> {
        val items = mutableListOf<QueuedSms>()
        readableDatabase.rawQuery(
            """
            SELECT id, sender, message, received_at, status, attempts, last_http_code, last_error, created_at_ms, updated_at_ms, next_retry_ms
            FROM $TABLE_QUEUE
            WHERE status = ? AND next_retry_ms <= ?
            ORDER BY id ASC
            LIMIT ?
            """.trimIndent(),
            arrayOf(STATUS_PENDING, nowMs.toString(), limit.toString())
        ).use { c ->
            while (c.moveToNext()) {
                items.add(
                    QueuedSms(
                        id = c.getLong(0),
                        sender = c.getString(1),
                        message = c.getString(2),
                        receivedAtIso = c.getString(3),
                        status = c.getString(4),
                        attempts = c.getInt(5),
                        lastHttpCode = c.getInt(6),
                        lastError = c.getString(7),
                        createdAtMs = c.getLong(8),
                        updatedAtMs = c.getLong(9),
                        nextRetryMs = c.getLong(10),
                    )
                )
            }
        }
        return items
    }

    @Synchronized
    fun markSent(id: Long, httpCode: Int, outcome: String) {
        val now = System.currentTimeMillis()
        val values = ContentValues().apply {
            put("status", STATUS_SENT)
            put("last_http_code", httpCode)
            put("last_error", outcome)
            put("updated_at_ms", now)
        }
        writableDatabase.update(TABLE_QUEUE, values, "id=?", arrayOf(id.toString()))
        pruneOldEntries()
    }

    @Synchronized
    fun markRetry(id: Long, previousAttempts: Int, httpCode: Int, error: String) {
        val now = System.currentTimeMillis()
        val nextAttempts = previousAttempts + 1
        val giveUp = nextAttempts >= MAX_ATTEMPTS
        val backoffSec = when {
            nextAttempts <= 1 -> 10L
            nextAttempts == 2 -> 25L
            nextAttempts == 3 -> 60L
            nextAttempts == 4 -> 120L
            nextAttempts == 5 -> 300L
            else -> 600L
        }
        val values = ContentValues().apply {
            put("status", if (giveUp) STATUS_FAILED else STATUS_PENDING)
            put("attempts", nextAttempts)
            put("last_http_code", httpCode)
            put("last_error", error.take(240))
            put("updated_at_ms", now)
            put("next_retry_ms", now + backoffSec * 1000L)
        }
        writableDatabase.update(TABLE_QUEUE, values, "id=?", arrayOf(id.toString()))
    }

    @Synchronized
    fun resetAllToPendingNow(): Int {
        val now = System.currentTimeMillis()
        val values = ContentValues().apply {
            put("status", STATUS_PENDING)
            put("next_retry_ms", now)
            put("updated_at_ms", now)
        }
        return writableDatabase.update(
            TABLE_QUEUE,
            values,
            "status IN (?, ?)",
            arrayOf(STATUS_PENDING, STATUS_FAILED)
        )
    }

    @Synchronized
    fun countPending(): Int {
        readableDatabase.rawQuery(
            "SELECT COUNT(*) FROM $TABLE_QUEUE WHERE status = ?",
            arrayOf(STATUS_PENDING)
        ).use { c ->
            return if (c.moveToFirst()) c.getInt(0) else 0
        }
    }

    @Synchronized
    fun countSent(): Int {
        readableDatabase.rawQuery(
            "SELECT COUNT(*) FROM $TABLE_QUEUE WHERE status = ?",
            arrayOf(STATUS_SENT)
        ).use { c ->
            return if (c.moveToFirst()) c.getInt(0) else 0
        }
    }

    @Synchronized
    fun listRecentLogs(limit: Int = 35): List<QueuedSms> {
        val items = mutableListOf<QueuedSms>()
        readableDatabase.rawQuery(
            """
            SELECT id, sender, message, received_at, status, attempts, last_http_code, last_error, created_at_ms, updated_at_ms, next_retry_ms
            FROM $TABLE_QUEUE
            ORDER BY id DESC
            LIMIT ?
            """.trimIndent(),
            arrayOf(limit.toString())
        ).use { c ->
            while (c.moveToNext()) {
                items.add(
                    QueuedSms(
                        id = c.getLong(0),
                        sender = c.getString(1),
                        message = c.getString(2),
                        receivedAtIso = c.getString(3),
                        status = c.getString(4),
                        attempts = c.getInt(5),
                        lastHttpCode = c.getInt(6),
                        lastError = c.getString(7),
                        createdAtMs = c.getLong(8),
                        updatedAtMs = c.getLong(9),
                        nextRetryMs = c.getLong(10),
                    )
                )
            }
        }
        return items
    }

    private fun pruneOldEntries() {
        writableDatabase.execSQL(
            """
            DELETE FROM $TABLE_QUEUE
            WHERE status = '$STATUS_SENT'
              AND id NOT IN (SELECT id FROM $TABLE_QUEUE ORDER BY id DESC LIMIT 100)
            """.trimIndent()
        )
    }

    companion object {
        private const val DB_NAME = "aqoonle_gateway.db"
        private const val DB_VERSION = 1
        private const val TABLE_QUEUE = "sms_queue"

        const val STATUS_PENDING = "PENDING"
        const val STATUS_SENT = "SENT"
        const val STATUS_FAILED = "FAILED"
        private const val MAX_ATTEMPTS = 60

        @Volatile
        private var instance: SmsQueueDb? = null

        fun get(context: Context): SmsQueueDb {
            return instance ?: synchronized(this) {
                instance ?: SmsQueueDb(context.applicationContext).also { instance = it }
            }
        }
    }
}
