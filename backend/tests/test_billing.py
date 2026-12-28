import unittest
from datetime import UTC, datetime, timedelta
from unittest.mock import patch

from app.db.models.billing import Subscription
from app.services.billing_service import (
    _FreeTrialKeyPool,
    build_billing_snapshot,
    compute_ussd_and_amount,
    estimate_token_cost_usd,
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


if __name__ == "__main__":
    unittest.main()
