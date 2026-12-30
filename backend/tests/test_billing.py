import hashlib
import hmac
import time
import unittest
from datetime import UTC, datetime, timedelta
from unittest.mock import patch

from app.api.v1.billing import _parse_sms_webhook_payload
from app.api.v1.founder import verify_founder_signature
from app.db.models.billing import PaymentRequest, Subscription
from app.services.billing_service import (
    _FreeTrialKeyPool,
    build_billing_snapshot,
    compute_ussd_and_amount,
    estimate_token_cost_usd,
)
from app.services.sms_autopay_service import (
    amounts_match,
    is_allowed_sender,
    normalize_phone_last9,
    parse_mobile_money_sms,
)


class BillingServiceTests(unittest.TestCase):
    def test_ussd_and_currency_calculations(self):
        recv, usd, local, ussd = compute_ussd_and_amount("starter", "zaad", "SLSH")
        self.assertEqual(recv, "637930329")
        self.assertEqual(usd, 0.5)
        self.assertEqual(local, 7000.0)
        self.assertEqual(ussd, "*220*637930329*7000#")

        recv, usd, local, ussd = compute_ussd_and_amount("plus", "zaad", "USD")
        self.assertEqual(ussd, "*880*637930329*2#")

        recv, usd, local, ussd = compute_ussd_and_amount("pro", "edahab", "USD")
        self.assertEqual(recv, "659119779")
        self.assertEqual(ussd, "*110*659119779*5.99#")

        recv, usd, local, ussd = compute_ussd_and_amount("plus", "edahab", "SLSH")
        self.assertEqual(local, 28000.0)
        self.assertEqual(ussd, "*770*659119779*28000#")

        recv, usd, local, ussd = compute_ussd_and_amount("pro", "evc_plus", "USD")
        self.assertEqual(recv, "637930329")
        self.assertEqual(ussd, "*712*637930329*5.99#")

        with self.assertRaises(ValueError):
            compute_ussd_and_amount("starter", "evc_plus", "SLSH")

    def test_margin_snapshot_hides_internal_budget_and_computes_percent(self):
        sub = Subscription(
            user_id=1,
            plan="plus",
            plan_price_usd=2.0,
            internal_budget_usd=0.20,
            internal_spent_usd=0.05,
            messages_used=42,
            started_at=datetime.now(UTC),
            expires_at=datetime.now(UTC) + timedelta(days=20),
        )
        snap = build_billing_snapshot(sub)
        self.assertEqual(snap["remaining_percent"], 75)
        self.assertEqual(snap["remaining_usd"], 1.5)
        self.assertTrue(snap["can_use_ask_ai"])
        self.assertNotIn("internal_budget_usd", snap)
        self.assertNotIn("internal_spent_usd", snap)

    def test_free_trial_key_pool_rotation_and_cooldown(self):
        pool = _FreeTrialKeyPool()
        with patch("app.services.billing_service.get_settings") as mock_settings:
            mock_settings.return_value.free_trial_api_keys = ["k1", "k2"]
            keys, wait = pool.get_available_keys()
            self.assertEqual(keys, ["k1", "k2"])
            self.assertEqual(wait, 0)

            pool.mark_rate_limited("k1", cooldown_seconds=30)
            keys2, wait2 = pool.get_available_keys()
            self.assertEqual(keys2, ["k2"])
            self.assertEqual(wait2, 0)

            pool.mark_rate_limited("k2", cooldown_seconds=30)
            keys3, wait3 = pool.get_available_keys()
            self.assertEqual(keys3, [])
            self.assertGreater(wait3, 0)

    def test_token_cost_floor(self):
        cost = estimate_token_cost_usd(0, 0, "gemini-3.5-flash-lite")
        self.assertGreater(cost, 0.0)

    def test_real_zaad_usd_and_slsh_sms_parsing(self):
        usd_sms = (
            "[-[--ZAAD SERVICES--]-] Tix: 16191479888, Waxaad $102 ka heshay  "
            "CABDIRISAAQ XASAN CAYDIID (636161606) Tar: 07/11/26 21:16:31, "
            "Hadhaagaaga:$124.0025.Warbixinta dhaqdhaqaaqyada ka hel Waafi http://onelink.to/waafi"
        )
        p1 = parse_mobile_money_sms(usd_sms, "ZAAD")
        self.assertIsNotNone(p1)
        assert p1 is not None
        self.assertEqual(p1.provider, "zaad")
        self.assertEqual(p1.currency, "USD")
        self.assertEqual(p1.amount, 102.0)
        self.assertEqual(p1.sender_phone_last9, "636161606")
        self.assertEqual(p1.tx_ref, "zaad:16191479888")

        slsh_sms = (
            "[-[--ZAAD SHILLING--]-] Tix: 16598047809, Waxaad SLSH3,000 ka heshay  "
            "JAAMAC CABDI  CABDILLE (633573829) Tar: 29/12/26 12:12:58, "
            "Hadhaagaaga:SLSH19,000.3.Promo Cusub oo Telesom beddeshay!"
        )
        p2 = parse_mobile_money_sms(slsh_sms, "ZAAD")
        self.assertIsNotNone(p2)
        assert p2 is not None
        self.assertEqual(p2.provider, "zaad")
        self.assertEqual(p2.currency, "SLSH")
        self.assertEqual(p2.amount, 3000.0)
        self.assertEqual(p2.sender_phone_last9, "633573829")
        self.assertEqual(p2.tx_ref, "zaad:16598047809")

    def test_sms_safety_rejects_outgoing_spoof_and_owner_phone(self):
        outgoing = (
            "[-[--ZAAD SERVICES--]-] Tix: 99999999, Waxaad $2 u dirtay "
            "AXMED CALI (634001122) Tar: 29/12/26 13:00:00"
        )
        self.assertIsNone(parse_mobile_money_sms(outgoing, "ZAAD"))

        own_phone = (
            "[-[--ZAAD SERVICES--]-] Tix: 88888888, Waxaad $2 ka heshay "
            "TEST (637930329) Tar: 29/12/26 13:00:00"
        )
        self.assertIsNone(parse_mobile_money_sms(own_phone, "ZAAD"))

        # Personal subscriber phone numbers cannot spoof Zaad sender headers
        self.assertFalse(is_allowed_sender("+252634001122", "[-[--ZAAD SERVICES--]-]"))
        self.assertTrue(is_allowed_sender("ZAAD", "[-[--ZAAD SERVICES--]-]"))
        self.assertEqual(normalize_phone_last9("+252 63-400 1122"), "634001122")
        self.assertEqual(normalize_phone_last9("0634001122"), "634001122")

    def test_amount_matching_rules(self):
        req_usd = PaymentRequest(
            user_id=1,
            plan="pro",
            provider="zaad",
            currency="USD",
            amount_usd=5.99,
            amount_local=5.99,
            sender_phone="634001122",
            receiver_phone="637930329",
            ussd_code="*880*637930329*5.99#",
        )
        self.assertTrue(amounts_match(req_usd, "USD", 5.99))
        self.assertFalse(amounts_match(req_usd, "USD", 2.00))
        self.assertFalse(amounts_match(req_usd, "SLSH", 84000))

        req_slsh = PaymentRequest(
            user_id=1,
            plan="plus",
            provider="zaad",
            currency="SLSH",
            amount_usd=2.0,
            amount_local=28000.0,
            sender_phone="634001122",
            receiver_phone="637930329",
            ussd_code="*220*637930329*28000#",
        )
        self.assertTrue(amounts_match(req_slsh, "SLSH", 28000.0))
        self.assertFalse(amounts_match(req_slsh, "SLSH", 20000.0))

    def test_macrodroid_unescaped_newlines_and_quotes_payload(self):
        raw_with_newline = (
            b'{"sender": "ZAAD", "message": "[-[--ZAAD SHILLING--]-] Tix: 1234567, '
            b'Waxaad SLSH7,000 ka heshay JAAMAC (633565361)\nHadhaagaaga: SLSH10,000"}'
        )
        parsed = _parse_sms_webhook_payload(raw_with_newline, "application/json")
        self.assertEqual(parsed["sender"], "ZAAD")
        self.assertIn("SLSH7,000", parsed["message"])

        raw_with_quotes = (
            b'{"sender": "ZAAD", "message": "Waxaad $2 ka heshay "CALI" (634001122)"}'
        )
        parsed2 = _parse_sms_webhook_payload(raw_with_quotes, "application/json")
        self.assertEqual(parsed2["sender"], "ZAAD")
        self.assertIn("634001122", parsed2["message"])

    def test_founder_hmac_signature_verification_and_expiry(self):
        secret = "founder-secret-123"
        now_ts = str(int(time.time()))
        method = "GET"
        path_q = "/v1/founder/dashboard?days=30"
        canonical = f"{method}\n{path_q}\n{now_ts}\n".encode()
        sig = hmac.new(secret.encode(), canonical, hashlib.sha256).hexdigest()

        with patch("app.api.v1.founder.get_settings") as mock_s:
            mock_s.return_value.SMS_WEBHOOK_SECRET = secret
            mock_s.return_value.is_production = True

            self.assertTrue(
                verify_founder_signature(
                    method=method,
                    path_and_query=path_q,
                    raw_body=b"",
                    timestamp_header=now_ts,
                    signature_header=sig,
                    secret_header=None,
                )
            )
            # Expired timestamp (> 300s) fails
            old_ts = str(int(time.time()) - 600)
            old_can = f"{method}\n{path_q}\n{old_ts}\n".encode()
            old_sig = hmac.new(secret.encode(), old_can, hashlib.sha256).hexdigest()
            self.assertFalse(
                verify_founder_signature(
                    method=method,
                    path_and_query=path_q,
                    raw_body=b"",
                    timestamp_header=old_ts,
                    signature_header=old_sig,
                    secret_header=None,
                )
            )
            # Tampered path fails
            self.assertFalse(
                verify_founder_signature(
                    method=method,
                    path_and_query="/v1/founder/users",
                    raw_body=b"",
                    timestamp_header=now_ts,
                    signature_header=sig,
                    secret_header=None,
                )
            )


if __name__ == "__main__":
    unittest.main()
