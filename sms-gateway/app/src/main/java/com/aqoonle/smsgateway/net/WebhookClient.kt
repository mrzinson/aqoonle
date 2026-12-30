package com.aqoonle.smsgateway.net

import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import org.json.JSONObject
import java.nio.charset.StandardCharsets
import java.util.concurrent.TimeUnit
import javax.crypto.Mac
import javax.crypto.spec.SecretKeySpec

data class DispatchResult(
    val ok: Boolean,
    val httpCode: Int,
    val outcome: String,
    val message: String,
)

object WebhookClient {

    private val jsonMediaType = "application/json; charset=utf-8".toMediaType()

    val httpClient: OkHttpClient by lazy {
        OkHttpClient.Builder()
            .dns(ResilientDns())
            .connectTimeout(15, TimeUnit.SECONDS)
            .readTimeout(25, TimeUnit.SECONDS)
            .writeTimeout(25, TimeUnit.SECONDS)
            .retryOnConnectionFailure(true)
            .build()
    }

    fun computeHmacSignature(secret: String, rawBody: ByteArray, timestampSec: String): String {
        val mac = Mac.getInstance("HmacSHA256")
        mac.init(SecretKeySpec(secret.toByteArray(StandardCharsets.UTF_8), "HmacSHA256"))
        mac.update(rawBody)
        mac.update(timestampSec.toByteArray(StandardCharsets.UTF_8))
        return mac.doFinal().joinToString("") { "%02x".format(it) }
    }

    fun sendSms(
        baseUrl: String,
        secret: String,
        sender: String,
        message: String,
        receivedAtIso: String,
    ): DispatchResult {
        val url = "${baseUrl.trimEnd('/')}/v1/billing/sms-webhook"
        val json = JSONObject().apply {
            put("sender", sender)
            put("message", message)
            put("receivedAt", receivedAtIso)
        }
        return postSignedJson(url, secret, json.toString())
    }

    fun sendHeartbeat(baseUrl: String, secret: String): DispatchResult {
        val url = "${baseUrl.trimEnd('/')}/v1/billing/sms-heartbeat"
        val json = JSONObject().apply {
            put("source", "aqoonle-pay-gateway")
        }
        return postSignedJson(url, secret, json.toString())
    }

    private fun postSignedJson(url: String, secret: String, jsonBody: String): DispatchResult {
        val cleanSecret = secret.trim()
        if (cleanSecret.isEmpty()) {
            return DispatchResult(
                ok = false,
                httpCode = 0,
                outcome = "missing_secret",
                message = "Webhook secret is empty",
            )
        }

        val rawBytes = jsonBody.toByteArray(StandardCharsets.UTF_8)
        val ts = (System.currentTimeMillis() / 1000L).toString()
        val sig = computeHmacSignature(cleanSecret, rawBytes, ts)

        val request = Request.Builder()
            .url(url)
            .header("X-Timestamp", ts)
            .header("X-Signature", sig)
            .post(rawBytes.toRequestBody(jsonMediaType))
            .build()

        return try {
            httpClient.newCall(request).execute().use { resp ->
                val bodyText = resp.body?.string().orEmpty()
                if (resp.isSuccessful) {
                    val parsed = runCatching { JSONObject(bodyText) }.getOrNull()
                    val outcome = parsed?.optString("outcome", "ok").orEmpty().ifEmpty { "ok" }
                    val paymentId = parsed?.optInt("payment_id", 0) ?: 0
                    val detail = if (paymentId > 0) "$outcome (#$paymentId)" else outcome
                    DispatchResult(ok = true, httpCode = resp.code, outcome = detail, message = bodyText)
                } else {
                    DispatchResult(
                        ok = false,
                        httpCode = resp.code,
                        outcome = "http_${resp.code}",
                        message = bodyText.ifBlank { "HTTP ${resp.code}" },
                    )
                }
            }
        } catch (exc: Exception) {
            DispatchResult(
                ok = false,
                httpCode = 0,
                outcome = exc.javaClass.simpleName,
                message = exc.message ?: exc.javaClass.simpleName,
            )
        }
    }
}
