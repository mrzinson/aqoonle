package com.aqoonle.smsgateway.net

import okhttp3.Dns
import okhttp3.OkHttpClient
import okhttp3.Request
import org.json.JSONObject
import java.net.InetAddress
import java.net.UnknownHostException
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.TimeUnit

/**
 * Resolves hostnames using system DNS first and falls back directly to
 * Cloudflare (1.1.1.1) and Google (8.8.8.8) DNS-over-HTTPS when mobile carrier
 * DNS fails in background/Doze mode (UnknownHostException).
 */
class ResilientDns : Dns {

    private data class CachedEntry(
        val addresses: List<InetAddress>,
        val resolvedAtMs: Long,
    )

    private val cache = ConcurrentHashMap<String, CachedEntry>()

    private val dohBootstrapClient = OkHttpClient.Builder()
        .dns(Dns.SYSTEM)
        .connectTimeout(6, TimeUnit.SECONDS)
        .readTimeout(6, TimeUnit.SECONDS)
        .build()

    override fun lookup(hostname: String): List<InetAddress> {
        val host = hostname.trim()
        if (host == "1.1.1.1" || host == "8.8.8.8" || isIpLiteral(host)) {
            return Dns.SYSTEM.lookup(host)
        }

        // 1. Try normal OS DNS first
        try {
            val sys = Dns.SYSTEM.lookup(host)
            if (sys.isNotEmpty()) {
                cache[host] = CachedEntry(sys, System.currentTimeMillis())
                return sys
            }
        } catch (_: UnknownHostException) {
            // Fall through to DoH
        }

        // 2. Fresh cache (< 10 min) avoids unnecessary DoH roundtrip if OS DNS just flaked
        val now = System.currentTimeMillis()
        val existing = cache[host]
        if (existing != null && (now - existing.resolvedAtMs) < FRESH_TTL_MS) {
            return existing.addresses
        }

        // 3. Query Cloudflare 1.1.1.1 and Google 8.8.8.8 directly over HTTPS (by IP, zero DNS)
        val dohEndpoints = listOf(
            "https://1.1.1.1/dns-query?name=$host&type=A",
            "https://8.8.8.8/resolve?name=$host&type=A",
        )
        for (url in dohEndpoints) {
            val resolved = queryDoh(host, url)
            if (resolved.isNotEmpty()) {
                cache[host] = CachedEntry(resolved, now)
                return resolved
            }
        }

        // 4. Stale fallback (< 24h) if network is momentarily degraded
        if (existing != null && (now - existing.resolvedAtMs) < STALE_TTL_MS) {
            return existing.addresses
        }

        throw UnknownHostException("Unable to resolve host \"$host\" via system DNS or DoH (1.1.1.1/8.8.8.8)")
    }

    private fun queryDoh(hostname: String, url: String): List<InetAddress> {
        return try {
            val req = Request.Builder()
                .url(url)
                .header("Accept", "application/dns-json")
                .build()
            dohBootstrapClient.newCall(req).execute().use { resp ->
                if (!resp.isSuccessful) return emptyList()
                val body = resp.body?.string().orEmpty()
                if (body.isEmpty()) return emptyList()
                val answers = JSONObject(body).optJSONArray("Answer") ?: return emptyList()
                val out = mutableListOf<InetAddress>()
                for (i in 0 until answers.length()) {
                    val item = answers.optJSONObject(i) ?: continue
                    if (item.optInt("type", 0) != 1) continue // IPv4 A record
                    val ip = item.optString("data", "").trim()
                    val bytes = parseIpv4Bytes(ip) ?: continue
                    out.add(InetAddress.getByAddress(hostname, bytes))
                }
                out
            }
        } catch (_: Exception) {
            emptyList()
        }
    }

    companion object {
        private const val FRESH_TTL_MS = 10 * 60 * 1000L
        private const val STALE_TTL_MS = 24 * 60 * 60 * 1000L

        internal fun parseIpv4Bytes(ip: String): ByteArray? {
            val parts = ip.split('.')
            if (parts.size != 4) return null
            val out = ByteArray(4)
            for (i in 0 until 4) {
                val n = parts[i].toIntOrNull() ?: return null
                if (n !in 0..255) return null
                out[i] = n.toByte()
            }
            return out
        }

        private fun isIpLiteral(host: String): Boolean {
            return parseIpv4Bytes(host) != null || host.contains(':')
        }
    }
}
