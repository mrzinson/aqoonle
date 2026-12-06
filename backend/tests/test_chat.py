import unittest
from unittest.mock import patch

from fastapi.testclient import TestClient

from app.db.session import get_db
from app.main import app
from app.services.gemini_service import build_system_instruction
from app.services.greeting_detector import derive_temporary_title, is_greeting_only


class _DummySession:
    async def execute(self, stmt):
        raise AssertionError("DB should not be called for guest chat")


class ChatApiTests(unittest.TestCase):
    def setUp(self):
        async def _override_db():
            yield _DummySession()

        app.dependency_overrides[get_db] = _override_db
        self.client = TestClient(app)

    def tearDown(self):
        app.dependency_overrides.clear()

    def test_system_prompt_contains_creator_and_app_knowledge(self):
        prompt = build_system_instruction(
            curriculum="somaliland",
            grade=12,
            subject="Physics",
            textbooks_only=False,
            student_name="Amina",
        )
        self.assertIn("Xamze Maxamuud Cali", prompt)
        self.assertIn("Zinson", prompt)
        self.assertIn("+252637930329", prompt)
        self.assertIn("Textbooks Only Mode: OFF", prompt)

    def test_stream_chat_sse_and_empty_validation(self):
        empty_res = self.client.post("/v1/chat/stream", json={"message": "   "})
        self.assertEqual(empty_res.status_code, 422)

        async def _fake_stream(**kwargs):
            yield "## Physics\n\n"
            yield "Waa barashada **tamarta** iyo **dhaqdhaqaaqa**."

        with patch("app.api.v1.chat.stream_gemini_chat", side_effect=_fake_stream):
            res = self.client.post(
                "/v1/chat/stream",
                json={"message": "Waa maxay physics?", "textbooks_only": False},
            )
        self.assertEqual(res.status_code, 200)
        self.assertIn("event: status", res.text)
        self.assertIn("event: delta", res.text)
        self.assertIn("event: done", res.text)
        self.assertIn("tamarta", res.text)

    def test_greeting_detection_and_temp_title(self):
        for g in ("Hi", "Hello!", "Asc", "Asalaamu Calaykum", "Wcs", "Subax wanaagsan", "السلام عليكم", "مرحبا"):
            self.assertTrue(is_greeting_only(g), f"Expected greeting-only for: {g}")

        for q in (
            "Asc sidee wadnuhu dhiigga u wareejiyaa?",
            "Hi, explain Newton's laws",
            "Waa maxay physics?",
            "Hello! Solve 2x + 5 = 15",
        ):
            self.assertFalse(is_greeting_only(q), f"Expected non-greeting for: {q}")

        self.assertEqual(derive_temporary_title("Waa maxay physics?"), "Waa maxay physics?")


if __name__ == "__main__":
    unittest.main()
