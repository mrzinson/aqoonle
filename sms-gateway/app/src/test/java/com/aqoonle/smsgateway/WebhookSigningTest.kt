package com.aqoonle.smsgateway

import com.aqoonle.smsgateway.net.ResilientDns
import com.aqoonle.smsgateway.net.WebhookClient
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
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
}
