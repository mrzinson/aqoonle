import asyncio
import unittest

from app.services.ai_exam_service import compute_letter_grade, grade_ai_exam


class AiExamServiceTests(unittest.TestCase):
    def test_letter_grade_thresholds(self):
        self.assertEqual(compute_letter_grade(96)[0], "A+")
        self.assertEqual(compute_letter_grade(88)[0], "A")
        self.assertEqual(compute_letter_grade(76)[0], "B")
        self.assertEqual(compute_letter_grade(62)[0], "C")
        self.assertEqual(compute_letter_grade(40)[0], "F")

    def test_local_mcq_and_true_false_grading(self):
        questions = [
            {
                "number": 1,
                "type": "mcq",
                "question": "What is H2O?",
                "options": ["Water", "Oxygen", "Hydrogen", "Carbon"],
                "correct_answer": "Water",
                "explanation": "H2O is water.",
            },
            {
                "number": 2,
                "type": "true_false",
                "question": "The Earth orbits the Sun.",
                "options": ["Run (True)", "Been (False)"],
                "correct_answer": "Run (True)",
                "explanation": "Earth revolves around the Sun.",
            },
        ]
        answers = {"1": "Water", "2": "Been (False)"}
        items, score, max_score, percent, letter, _, p_tok, o_tok, _ = asyncio.run(
            grade_ai_exam(
                questions=questions,
                answers=answers,
                model_name="gemini-3.5-flash-lite",
            )
        )
        self.assertEqual(score, 1.0)
        self.assertEqual(max_score, 2.0)
        self.assertEqual(percent, 50)
        self.assertEqual(letter, "F")
        self.assertTrue(items[0]["is_correct"])
        self.assertFalse(items[1]["is_correct"])
        self.assertIn("Run (True)", items[1]["green_pen_correction"])
        self.assertEqual(p_tok, 0)
        self.assertEqual(o_tok, 0)


if __name__ == "__main__":
    unittest.main()
