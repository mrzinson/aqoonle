import unittest

from app.api.v1.study_coach import READY_TEMPLATES, compute_attendance_status


class StudyCoachTests(unittest.TestCase):
    def test_attendance_status_classification(self) -> None:
        self.assertEqual(
            compute_attendance_status(
                missed=True, delay_minutes=0, scheduled_minutes=40, actual_seconds=0
            ),
            "missed",
        )
        self.assertEqual(
            compute_attendance_status(
                missed=False, delay_minutes=5, scheduled_minutes=40, actual_seconds=2400
            ),
            "on_time",
        )
        self.assertEqual(
            compute_attendance_status(
                missed=False, delay_minutes=18, scheduled_minutes=40, actual_seconds=2400
            ),
            "late",
        )
        self.assertEqual(
            compute_attendance_status(
                missed=False, delay_minutes=0, scheduled_minutes=40, actual_seconds=900
            ),
            "early_exit",
        )

    def test_ready_templates_present(self) -> None:
        keys = {t["key"] for t in READY_TEMPLATES}
        self.assertIn("form4_exam_prep", keys)
        self.assertIn("weekend_revision", keys)
        self.assertIn("catch_up_14", keys)


if __name__ == "__main__":
    unittest.main()
