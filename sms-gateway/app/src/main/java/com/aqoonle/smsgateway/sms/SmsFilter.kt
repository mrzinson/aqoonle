package com.aqoonle.smsgateway.sms

object SmsFilter {

    private val PROVIDER_KEYWORDS = listOf(
        "ZAAD",
        "TELESOM",
        "EDAHAB",
        "SOMTEL",
        "EVC",
        "HORMUUD",
        "WAAFI",
    )

    fun isPaymentSms(sender: String, body: String, mobileMoneyOnly: Boolean = true): Boolean {
        val cleanBody = body.trim()
        if (cleanBody.isEmpty()) return false
        if (!mobileMoneyOnly) return true

        val combinedUpper = "${sender.trim()} $cleanBody".uppercase()
        if (PROVIDER_KEYWORDS.any { combinedUpper.contains(it) }) {
            return true
        }
        val hasTransferPhrase =
            combinedUpper.contains("KA HESHAY") || combinedUpper.contains("YOU RECEIVED")
        val hasCurrencyHint =
            combinedUpper.contains("$") ||
                combinedUpper.contains("SLSH") ||
                combinedUpper.contains("SL.SH")
        return hasTransferPhrase && hasCurrencyHint
    }
}
