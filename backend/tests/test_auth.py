import hashlib
import hmac
import json
import unittest
from datetime import UTC, datetime

from fastapi.testclient import TestClient

from app.api.v1 import auth as auth_module
from app.core.security import hash_password, normalize_phone
from app.db.models.user import User
from app.db.models.verification import WhatsAppVerification
from app.db.session import get_db
from app.main import app


class _FakeResult:
    def __init__(self, item):
        self._item = item

    def scalar_one_or_none(self):
        return self._item


class _FakeAsyncSession:
    """In-memory async session stub for testing auth & WhatsApp bot endpoints without live MySQL."""

    def __init__(self, users: list[User], verifications: list[WhatsAppVerification]):
        self.users = users
        self.verifications = verifications
        self._next_user_id = 1
        self._next_verif_id = 1

    def add(self, obj):
        now = datetime.now(UTC)
        if isinstance(obj, User):
            if getattr(obj, "id", None) is None:
                obj.id = self._next_user_id
                self._next_user_id += 1
            obj.created_at = getattr(obj, "created_at", None) or now
            obj.updated_at = getattr(obj, "updated_at", None) or now
            self.users.append(obj)
        elif isinstance(obj, WhatsAppVerification):
            if getattr(obj, "id", None) is None:
                obj.id = self._next_verif_id
                self._next_verif_id += 1
            obj.created_at = getattr(obj, "created_at", None) or now
            self.verifications.append(obj)

    async def flush(self):
        return None

    async def commit(self):
        return None

    async def refresh(self, obj):
        return None

    async def delete(self, obj):
        if obj in self.users:
            self.users.remove(obj)

    async def execute(self, stmt):
        sql = str(stmt)
        params = stmt.compile().params
        if "FROM users" in sql:
            for key, val in params.items():
                if "phone" in key:
                    return _FakeResult(next((u for u in self.users if u.phone == val), None))
                if "email" in key:
                    return _FakeResult(next((u for u in self.users if u.email == val), None))
                if "google_sub" in key:
                    return _FakeResult(next((u for u in self.users if u.google_sub == val), None))
                if "id" in key:
                    return _FakeResult(next((u for u in self.users if u.id == val), None))
        if "FROM whatsapp_verifications" in sql:
            for key, val in params.items():
                if "code" in key:
                    now = datetime.now(UTC)
                    match = next(
                        (
                            v
                            for v in self.verifications
                            if v.code == val and v.status == "pending" and v.expires_at > now
                        ),
                        None,
                    )
                    return _FakeResult(match)
                if "session_token" in key:
                    return _FakeResult(next((v for v in self.verifications if v.session_token == val), None))
        return _FakeResult(None)


class AuthApiTests(unittest.TestCase):
    def setUp(self):
        self.users: list[User] = []
        self.verifications: list[WhatsAppVerification] = []
        self.fake_db = _FakeAsyncSession(self.users, self.verifications)

        async def _override_get_db():
            yield self.fake_db

        app.dependency_overrides[get_db] = _override_get_db
        self.client = TestClient(app)

    def tearDown(self):
        app.dependency_overrides.clear()

    def test_phone_and_email_signup_login_and_onboarding(self):
        # 1. Phone signup
        res = self.client.post(
            "/v1/auth/signup",
            json={"name": "Amina Ali", "phone": "0615551234", "password": "password123"},
        )
        self.assertEqual(res.status_code, 201)
        data = res.json()
        self.assertTrue(data["is_new_user"])
        self.assertEqual(data["user"]["phone"], "+252615551234")
        token = data["access_token"]

        # Duplicate phone -> 409
        dup = self.client.post(
            "/v1/auth/signup",
            json={"name": "Amina", "phone": "+252615551234", "password": "password123"},
        )
        self.assertEqual(dup.status_code, 409)

        # 2. Complete mandatory onboarding (Age 18+ + Terms)
        onb_bad = self.client.post(
            "/v1/auth/onboarding",
            headers={"Authorization": f"Bearer {token}"},
            json={
                "curriculum": "somaliland",
                "grade": 12,
                "age": 17,
                "accepted_terms": True,
            },
        )
        self.assertEqual(onb_bad.status_code, 422)

        onb_ok = self.client.post(
            "/v1/auth/onboarding",
            headers={"Authorization": f"Bearer {token}"},
            json={
                "curriculum": "somaliland",
                "grade": 12,
                "age": 18,
                "accepted_terms": True,
            },
        )
        self.assertEqual(onb_ok.status_code, 200)
        self.assertEqual(onb_ok.json()["age"], 18)
        self.assertTrue(onb_ok.json()["accepted_terms"])

        # 3. Phone login
        login_res = self.client.post(
            "/v1/auth/login",
            json={"phone": "+252615551234", "password": "password123"},
        )
        self.assertEqual(login_res.status_code, 200)
        self.assertFalse(login_res.json()["is_new_user"])

        # Wrong password -> 401
        bad_login = self.client.post(
            "/v1/auth/login",
            json={"phone": "+252615551234", "password": "wrongpassword"},
        )
        self.assertEqual(bad_login.status_code, 401)

        # 4. Email signup + login + delete account
        email_res = self.client.post(
            "/v1/auth/signup",
            json={"name": "Hassan Omar", "email": "Hassan@Aqoonle.so", "password": "password123"},
        )
        self.assertEqual(email_res.status_code, 201)
        email_token = email_res.json()["access_token"]

        email_login = self.client.post(
            "/v1/auth/login",
            json={"email": "hassan@aqoonle.so", "password": "password123"},
        )
        self.assertEqual(email_login.status_code, 200)

        del_res = self.client.delete(
            "/v1/auth/me",
            headers={"Authorization": f"Bearer {email_token}"},
        )
        self.assertEqual(del_res.status_code, 204)

    def test_whatsapp_bot_flow_and_hmac_signature(self):
        # 1. Initiate WhatsApp code
        init_res = self.client.post("/v1/auth/whatsapp/initiate", json={"phone": "0615009988"})
        self.assertEqual(init_res.status_code, 200)
        init_data = init_res.json()
        code = init_data["code"]
        session_token = init_data["session_token"]
        self.assertTrue(code.startswith("A+V"))

        # 2. Webhook handshake
        orig_verify = auth_module.settings.WHATSAPP_VERIFY_TOKEN
        orig_secret = auth_module.settings.WHATSAPP_APP_SECRET
        auth_module.settings.WHATSAPP_VERIFY_TOKEN = "test_verify_token"
        auth_module.settings.WHATSAPP_APP_SECRET = "test_app_secret"
        try:
            hs = self.client.get(
                "/v1/auth/whatsapp/webhook",
                params={
                    "hub.mode": "subscribe",
                    "hub.verify_token": "test_verify_token",
                    "hub.challenge": "challenge_ok",
                },
            )
            self.assertEqual(hs.status_code, 200)
            self.assertEqual(hs.text, "challenge_ok")

            # 3. Meta Cloud API webhook with invalid signature -> 403
            wa_payload = json.dumps(
                {
                    "entry": [
                        {
                            "changes": [
                                {
                                    "value": {
                                        "messages": [
                                            {
                                                "from": "252615009988",
                                                "type": "text",
                                                "text": {"body": code},
                                            }
                                        ]
                                    }
                                }
                            ]
                        }
                    ]
                }
            ).encode("utf-8")

            bad_sig = self.client.post(
                "/v1/auth/whatsapp/webhook",
                content=wa_payload,
                headers={"X-Hub-Signature-256": "sha256=invalid"},
            )
            self.assertEqual(bad_sig.status_code, 403)

            # 4. Valid HMAC signature -> 200 verified
            valid_sig = "sha256=" + hmac.new(b"test_app_secret", wa_payload, hashlib.sha256).hexdigest()
            ok_webhook = self.client.post(
                "/v1/auth/whatsapp/webhook",
                content=wa_payload,
                headers={"X-Hub-Signature-256": valid_sig, "Content-Type": "application/json"},
            )
            self.assertEqual(ok_webhook.status_code, 200)
            self.assertEqual(ok_webhook.json()["status"], "success")
        finally:
            auth_module.settings.WHATSAPP_VERIFY_TOKEN = orig_verify
            auth_module.settings.WHATSAPP_APP_SECRET = orig_secret

        # 5. Check verification returns JWT
        check_res = self.client.post(
            "/v1/auth/whatsapp/check",
            json={"session_token": session_token},
        )
        self.assertEqual(check_res.status_code, 200)
        check_data = check_res.json()
        self.assertTrue(check_data["verified"])
        self.assertIsNotNone(check_data["access_token"])
        self.assertEqual(check_data["user"]["phone"], normalize_phone("0615009988"))

    def test_password_hash_helper(self):
        hashed = hash_password("aqoonle123")
        self.assertNotEqual(hashed, "aqoonle123")
        self.assertTrue(hashed.startswith("$2"))


if __name__ == "__main__":
    unittest.main()
