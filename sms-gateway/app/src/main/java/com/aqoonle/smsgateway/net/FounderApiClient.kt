package com.aqoonle.smsgateway.net

import okhttp3.MediaType.Companion.toMediaType
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import org.json.JSONArray
import org.json.JSONObject
import java.nio.charset.StandardCharsets
import javax.crypto.Mac
import javax.crypto.spec.SecretKeySpec

data class ProviderRevenueRow(
    val label: String,
    val count: Int,
    val usd: Double,
    val local: Double,
    val currency: String,
)

data class PlanRevenueRow(
    val label: String,
    val count: Int,
    val usd: Double,
)

data class ModelCostRow(
    val model: String,
    val usedFreePool: Boolean,
    val requests: Int,
    val promptTokens: Long,
    val outputTokens: Long,
    val costUsd: Double,
)

data class SourceCostRow(
    val source: String,
    val requests: Int,
    val costUsd: Double,
)

data class PendingPaymentItem(
    val id: Long,
    val userName: String,
    val userContact: String,
    val plan: String,
    val provider: String,
    val currency: String,
    val amountUsd: Double,
    val amountLocal: Double,
    val senderPhone: String,
    val createdAt: String,
)

data class RecentPaymentItem(
    val id: Long,
    val userName: String,
    val plan: String,
    val provider: String,
    val currency: String,
    val amountUsd: Double,
    val amountLocal: Double,
    val senderPhone: String,
    val status: String,
    val createdAt: String,
)

data class FounderDashboardData(
    val periodDays: Int,
    val revenuePeriodUsd: Double,
    val revenueTodayUsd: Double,
    val revenueAllTimeUsd: Double,
    val approvedCount: Int,
    val pendingCount: Int,
    val paidAiCostUsd: Double,
    val freePoolAiCostUsd: Double,
    val legacySubSpentUsd: Double,
    val promptTokens: Long,
    val outputTokens: Long,
    val totalAiRequests: Int,
    val netProfitUsd: Double,
    val marginPercent: Double,
    val totalUsers: Int,
    val newUsersInPeriod: Int,
    val freeTrialUsers: Int,
    val starterActive: Int,
    val plusActive: Int,
    val proActive: Int,
    val expiredUsers: Int,
    val byProvider: List<ProviderRevenueRow>,
    val byPlan: List<PlanRevenueRow>,
    val byModel: List<ModelCostRow>,
    val bySource: List<SourceCostRow>,
    val pendingPayments: List<PendingPaymentItem>,
    val recentPayments: List<RecentPaymentItem>,
)

data class FounderUserRow(
    val id: Long,
    val name: String,
    val phone: String,
    val email: String,
    val curriculum: String,
    val state: String,
    val grade: Int?,
    val plan: String,
    val isExpired: Boolean,
    val messagesUsed: Int,
    val totalPaidUsd: Double,
    val aiCostUsd: Double,
    val createdAt: String,
)

data class FounderUsersData(
    val totalUsers: Int,
    val somalilandCount: Int,
    val somaliaFederalCount: Int,
    val unsetCount: Int,
    val items: List<FounderUserRow>,
)

data class FounderSystemData(
    val appEnv: String,
    val databaseOk: Boolean,
    val databaseLatencyMs: Double,
    val autoPayEnabled: Boolean,
    val autoPayDryRun: Boolean,
    val autoPayMaxUsd: Double,
    val slshRate: Int,
    val lastGatewayHeartbeat: String?,
    val smsReceiptsTotal: Int,
    val smsReceiptsMatched: Int,
    val lastSmsAt: String?,
    val chatModel: String,
    val proModel: String,
    val visionModel: String,
    val embedModel: String,
    val freeTrialKeysCount: Int,
    val paidKeyConfigured: Boolean,
    val booksTotal: Int,
    val booksReady: Int,
    val pagesIndexed: Int,
    val examsTotal: Int,
    val verifiedQuestions: Int,
    val qdrantConfigured: Boolean,
    val qdrantOnline: Boolean,
    val qdrantVectorsCount: Long,
)

data class ApiResponse<T>(
    val ok: Boolean,
    val data: T? = null,
    val error: String = "",
)

object FounderApiClient {

    private val jsonMediaType = "application/json; charset=utf-8".toMediaType()

    fun computeCanonicalSignature(
        secret: String,
        method: String,
        pathAndQuery: String,
        timestampSec: String,
        rawBody: ByteArray,
    ): String {
        val prefix = "${method.uppercase()}\n$pathAndQuery\n$timestampSec\n".toByteArray(StandardCharsets.UTF_8)
        val mac = Mac.getInstance("HmacSHA256")
        mac.init(SecretKeySpec(secret.toByteArray(StandardCharsets.UTF_8), "HmacSHA256"))
        mac.update(prefix)
        mac.update(rawBody)
        return mac.doFinal().joinToString("") { "%02x".format(it) }
    }

    private fun executeSigned(
        baseUrl: String,
        secret: String,
        method: String,
        pathAndQuery: String,
        jsonBody: String? = null,
    ): Pair<Int, String> {
        val cleanSecret = secret.trim()
        if (cleanSecret.isEmpty()) {
            return 0 to "Missing SMS_WEBHOOK_SECRET"
        }
        val cleanUrl = "${baseUrl.trimEnd('/')}$pathAndQuery"
        val rawBody = jsonBody?.toByteArray(StandardCharsets.UTF_8) ?: ByteArray(0)
        val ts = (System.currentTimeMillis() / 1000L).toString()
        val sig = computeCanonicalSignature(cleanSecret, method, pathAndQuery, ts, rawBody)

        val builder = Request.Builder()
            .url(cleanUrl)
            .header("X-Timestamp", ts)
            .header("X-Signature", sig)

        if (method.equals("POST", ignoreCase = true)) {
            builder.post(rawBody.toRequestBody(jsonMediaType))
        } else {
            builder.get()
        }

        return WebhookClient.httpClient.newCall(builder.build()).execute().use { resp ->
            resp.code to (resp.body?.string().orEmpty())
        }
    }

    fun fetchDashboard(baseUrl: String, secret: String, days: Int): ApiResponse<FounderDashboardData> {
        return try {
            val path = "/v1/founder/dashboard?days=$days"
            val (code, body) = executeSigned(baseUrl, secret, "GET", path)
            if (code !in 200..299) {
                return ApiResponse(false, error = if (code == 403) "Invalid secret (403)" else "HTTP $code")
            }
            val root = JSONObject(body)
            val rev = root.getJSONObject("revenue")
            val ai = root.getJSONObject("ai_cost")
            val profit = root.getJSONObject("profit")
            val users = root.getJSONObject("users")

            val provList = rev.optJSONArray("by_provider").toList { o ->
                ProviderRevenueRow(
                    label = o.optString("label"),
                    count = o.optInt("count"),
                    usd = o.optDouble("usd"),
                    local = o.optDouble("local"),
                    currency = o.optString("currency"),
                )
            }
            val planList = rev.optJSONArray("by_plan").toList { o ->
                PlanRevenueRow(
                    label = o.optString("label"),
                    count = o.optInt("count"),
                    usd = o.optDouble("usd"),
                )
            }
            val modelList = ai.optJSONArray("by_model").toList { o ->
                ModelCostRow(
                    model = o.optString("model"),
                    usedFreePool = o.optBoolean("used_free_pool"),
                    requests = o.optInt("requests"),
                    promptTokens = o.optLong("prompt_tokens"),
                    outputTokens = o.optLong("output_tokens"),
                    costUsd = o.optDouble("cost_usd"),
                )
            }
            val sourceList = ai.optJSONArray("by_source").toList { o ->
                SourceCostRow(
                    source = o.optString("source"),
                    requests = o.optInt("requests"),
                    costUsd = o.optDouble("cost_usd"),
                )
            }
            val pendingList = root.optJSONArray("pending_payments").toList { o ->
                PendingPaymentItem(
                    id = o.optLong("id"),
                    userName = o.optString("user_name"),
                    userContact = o.optString("user_contact"),
                    plan = o.optString("plan"),
                    provider = o.optString("provider"),
                    currency = o.optString("currency"),
                    amountUsd = o.optDouble("amount_usd"),
                    amountLocal = o.optDouble("amount_local"),
                    senderPhone = o.optString("sender_phone"),
                    createdAt = o.optString("created_at"),
                )
            }
            val recentList = root.optJSONArray("recent_payments").toList { o ->
                RecentPaymentItem(
                    id = o.optLong("id"),
                    userName = o.optString("user_name"),
                    plan = o.optString("plan"),
                    provider = o.optString("provider"),
                    currency = o.optString("currency"),
                    amountUsd = o.optDouble("amount_usd"),
                    amountLocal = o.optDouble("amount_local"),
                    senderPhone = o.optString("sender_phone"),
                    status = o.optString("status"),
                    createdAt = o.optString("created_at"),
                )
            }

            ApiResponse(
                ok = true,
                data = FounderDashboardData(
                    periodDays = root.optInt("period_days", days),
                    revenuePeriodUsd = rev.optDouble("period_usd"),
                    revenueTodayUsd = rev.optDouble("today_usd"),
                    revenueAllTimeUsd = rev.optDouble("all_time_usd"),
                    approvedCount = rev.optInt("approved_count"),
                    pendingCount = rev.optInt("pending_count"),
                    paidAiCostUsd = ai.optDouble("paid_cost_usd"),
                    freePoolAiCostUsd = ai.optDouble("free_pool_cost_usd"),
                    legacySubSpentUsd = ai.optDouble("legacy_sub_spent_usd"),
                    promptTokens = ai.optLong("prompt_tokens"),
                    outputTokens = ai.optLong("output_tokens"),
                    totalAiRequests = ai.optInt("total_requests"),
                    netProfitUsd = profit.optDouble("net_profit_usd"),
                    marginPercent = profit.optDouble("margin_percent"),
                    totalUsers = users.optInt("total"),
                    newUsersInPeriod = users.optInt("new_in_period"),
                    freeTrialUsers = users.optInt("free_trial"),
                    starterActive = users.optInt("starter"),
                    plusActive = users.optInt("plus"),
                    proActive = users.optInt("pro"),
                    expiredUsers = users.optInt("expired"),
                    byProvider = provList,
                    byPlan = planList,
                    byModel = modelList,
                    bySource = sourceList,
                    pendingPayments = pendingList,
                    recentPayments = recentList,
                ),
            )
        } catch (exc: Exception) {
            ApiResponse(false, error = exc.message ?: exc.javaClass.simpleName)
        }
    }

    fun submitPaymentDecision(
        baseUrl: String,
        secret: String,
        paymentId: Long,
        action: String,
    ): ApiResponse<String> {
        return try {
            val path = "/v1/founder/payments/$paymentId/decision"
            val bodyJson = JSONObject().put("action", action).toString()
            val (code, body) = executeSigned(baseUrl, secret, "POST", path, bodyJson)
            if (code !in 200..299) {
                return ApiResponse(false, error = "HTTP $code")
            }
            val status = JSONObject(body).optString("status", action)
            ApiResponse(true, data = status)
        } catch (exc: Exception) {
            ApiResponse(false, error = exc.message ?: exc.javaClass.simpleName)
        }
    }

    fun fetchUsers(
        baseUrl: String,
        secret: String,
        query: String,
        plan: String,
    ): ApiResponse<FounderUsersData> {
        return try {
            val qEnc = java.net.URLEncoder.encode(query.trim(), "UTF-8")
            val pEnc = java.net.URLEncoder.encode(plan.trim(), "UTF-8")
            val path = "/v1/founder/users?q=$qEnc&plan=$pEnc&limit=50&offset=0"
            val (code, body) = executeSigned(baseUrl, secret, "GET", path)
            if (code !in 200..299) {
                return ApiResponse(false, error = "HTTP $code")
            }
            val root = JSONObject(body)
            val cur = root.getJSONObject("curriculum")
            val items = root.optJSONArray("items").toList { o ->
                FounderUserRow(
                    id = o.optLong("id"),
                    name = o.optString("name"),
                    phone = o.optString("phone"),
                    email = o.optString("email"),
                    curriculum = o.optString("curriculum"),
                    state = o.optString("state"),
                    grade = if (o.isNull("grade")) null else o.optInt("grade"),
                    plan = o.optString("plan"),
                    isExpired = o.optBoolean("is_expired"),
                    messagesUsed = o.optInt("messages_used"),
                    totalPaidUsd = o.optDouble("total_paid_usd"),
                    aiCostUsd = o.optDouble("ai_cost_usd"),
                    createdAt = o.optString("created_at"),
                )
            }
            ApiResponse(
                ok = true,
                data = FounderUsersData(
                    totalUsers = root.optInt("total_users"),
                    somalilandCount = cur.optInt("somaliland"),
                    somaliaFederalCount = cur.optInt("somalia_federal"),
                    unsetCount = cur.optInt("unset"),
                    items = items,
                ),
            )
        } catch (exc: Exception) {
            ApiResponse(false, error = exc.message ?: exc.javaClass.simpleName)
        }
    }

    fun fetchSystemStatus(baseUrl: String, secret: String): ApiResponse<FounderSystemData> {
        return try {
            val (code, body) = executeSigned(baseUrl, secret, "GET", "/v1/founder/system")
            if (code !in 200..299) {
                return ApiResponse(false, error = "HTTP $code")
            }
            val root = JSONObject(body)
            val ap = root.getJSONObject("auto_pay")
            val m = root.getJSONObject("models")
            val cat = root.getJSONObject("catalog")
            val qd = root.getJSONObject("qdrant")

            ApiResponse(
                ok = true,
                data = FounderSystemData(
                    appEnv = root.optString("app_env"),
                    databaseOk = root.optBoolean("database_ok"),
                    databaseLatencyMs = root.optDouble("database_latency_ms"),
                    autoPayEnabled = ap.optBoolean("enabled"),
                    autoPayDryRun = ap.optBoolean("dry_run"),
                    autoPayMaxUsd = ap.optDouble("max_usd"),
                    slshRate = ap.optInt("slsh_rate"),
                    lastGatewayHeartbeat = ap.optString("last_gateway_heartbeat").ifBlank { null },
                    smsReceiptsTotal = ap.optInt("sms_receipts_total"),
                    smsReceiptsMatched = ap.optInt("sms_receipts_matched"),
                    lastSmsAt = ap.optString("last_sms_at").ifBlank { null },
                    chatModel = m.optString("chat"),
                    proModel = m.optString("pro"),
                    visionModel = m.optString("vision"),
                    embedModel = m.optString("embed"),
                    freeTrialKeysCount = m.optInt("free_trial_keys_count"),
                    paidKeyConfigured = m.optBoolean("paid_key_configured"),
                    booksTotal = cat.optInt("books_total"),
                    booksReady = cat.optInt("books_ready"),
                    pagesIndexed = cat.optInt("pages_indexed"),
                    examsTotal = cat.optInt("exams_total"),
                    verifiedQuestions = cat.optInt("verified_questions"),
                    qdrantConfigured = qd.optBoolean("configured"),
                    qdrantOnline = qd.optBoolean("online"),
                    qdrantVectorsCount = qd.optLong("vectors_count"),
                ),
            )
        } catch (exc: Exception) {
            ApiResponse(false, error = exc.message ?: exc.javaClass.simpleName)
        }
    }

    private inline fun <T> JSONArray?.toList(mapper: (JSONObject) -> T): List<T> {
        if (this == null) return emptyList()
        val list = ArrayList<T>(length())
        for (i in 0 until length()) {
            val obj = optJSONObject(i) ?: continue
            list.add(mapper(obj))
        }
        return list
    }
}
