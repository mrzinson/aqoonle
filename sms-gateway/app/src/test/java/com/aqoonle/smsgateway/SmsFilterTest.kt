package com.aqoonle.smsgateway

import com.aqoonle.smsgateway.sms.SmsFilter
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class SmsFilterTest {

    @Test
    fun allowsRealZaadUsdAndSlshSms() {
        val usdSms =
            "[-[--ZAAD SERVICES--]-] Tix: 16191479888, Waxaad \$102 ka heshay  CABDIRISAAQ (636161606) Tar: 07/11/26 21:16:31"
        val slshSms =
            "[-[--ZAAD SHILLING--]-] Tix: 16598047809, Waxaad SLSH3,000 ka heshay  JAAMAC (633573829) Tar: 29/12/26 12:12:58"

        assertTrue(SmsFilter.isPaymentSms("ZAAD", usdSms))
        assertTrue(SmsFilter.isPaymentSms("ZAAD", slshSms))
        assertTrue(SmsFilter.isPaymentSms("880", slshSms))
    }

    @Test
    fun allowsEdahabAndEvcPlus() {
        assertTrue(
            SmsFilter.isPaymentSms(
                "EDAHAB",
                "Waxaad \$5 ka heshay Axmed Cali (659001122)",
            )
        )
        assertTrue(
            SmsFilter.isPaymentSms(
                "EVCPlus",
                "Waxaad \$2 ka heshay Xamze (615001122)",
            )
        )
    }

    @Test
    fun rejectsPersonalChatsAndOtpWhenFilterEnabled() {
        assertFalse(SmsFilter.isPaymentSms("+252634445566", "Asc sxb xagee joogtaa?"))
        assertFalse(SmsFilter.isPaymentSms("WhatsApp", "Your WhatsApp code is 482-910"))
        assertTrue(SmsFilter.isPaymentSms("WhatsApp", "Your code is 482-910", mobileMoneyOnly = false))
    }
}
