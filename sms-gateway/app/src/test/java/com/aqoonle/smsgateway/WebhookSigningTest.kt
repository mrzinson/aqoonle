package com.aqoonle.smsgateway

import com.aqoonle.smsgateway.data.GatewayPrefs
import com.aqoonle.smsgateway.net.FounderApiClient
import com.aqoonle.smsgateway.net.ResilientDns
import com.aqoonle.smsgateway.net.WebhookClient
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Test
import java.nio.charset.StandardCharsets
import javax.crypto.Mac
import javax.crypto.spec.SecretKeySpec

class WebhookSigningTest {

    @Test
    fun hmacMatchesBackendRawBodyPlusTimestampSpec() {
        val secret = "test-secret-key"
        val body = """{"sender":"ZAAD","message":"Waxaad \$5 ka heshay Test (633565361)"}"""
            .toByteArray(StandardCharsets.UTF_8)
        val ts = "1798670000"

        val actual = WebhookClient.computeHmacSignature(secret, body, ts)

        val mac = Mac.getInstance("HmacSHA256")
        mac.init(SecretKeySpec(secret.toByteArray(StandardCharsets.UTF_8), "HmacSHA256"))
        val expected = mac.doFinal(body + ts.toByteArray(StandardCharsets.UTF_8))
            .joinToString("") { "%02x".format(it) }

        assertEquals(expected, actual)
        assertEquals(64, actual.length)
    }

    @Test
    fun parsesIpv4BytesSafely() {
        assertArrayEquals(
            byteArrayOf(104.toByte(), 21.toByte(), 1.toByte(), 2.toByte()),
            ResilientDns.parseIpv4Bytes("104.21.1.2"),
        )
        assertNull(ResilientDns.parseIpv4Bytes("999.1.1.1"))
        assertNull(ResilientDns.parseIpv4Bytes("aqoonle.onrender.com"))
    }

    @Test
    fun founderCanonicalSignatureMatchesBackendSpec() {
        val secret = "founder-secret"
        val method = "GET"
        val pathQ = "/v1/founder/dashboard?days=30"
        val ts = "1798670000"
        val actual = FounderApiClient.computeCanonicalSignature(secret, method, pathQ, ts, ByteArray(0))

        val mac = Mac.getInstance("HmacSHA256")
        mac.init(SecretKeySpec(secret.toByteArray(StandardCharsets.UTF_8), "HmacSHA256"))
        val expected = mac.doFinal("$method\n$pathQ\n$ts\n".toByteArray(StandardCharsets.UTF_8))
            .joinToString("") { "%02x".format(it) }
        assertEquals(expected, actual)
    }

    @Test
    fun pinHashIsSaltedAndDeterministic() {
        val h1 = GatewayPrefs.hashPin("4821", "saltA")
        val h2 = GatewayPrefs.hashPin("4821", "saltA")
        val h3 = GatewayPrefs.hashPin("4821", "saltB")
        assertEquals(h1, h2)
        assertNotEquals(h1, h3)
    }
}
