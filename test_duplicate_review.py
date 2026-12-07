"""Run python -m unittest -v test_duplicate_review from the repository root."""
import sqlite3
import unittest
from pathlib import Path

from duplicate_review import candidates


class DuplicateReviewTests(unittest.TestCase):
    def setUp(self):
        self.db = sqlite3.connect(":memory:")
        self.addCleanup(self.db.close)
        schema = Path(__file__).parent / "sql" / "01_schema.sql"
        self.db.executescript(schema.read_text(encoding="utf-8-sig"))
        self.db.execute("PRAGMA foreign_keys = ON")
        self.db.executemany(
            "INSERT INTO users(user_id, username, email, password_hash, first_name, last_name) "
            "VALUES (?, ?, ?, 'fixture', 'Test', 'Owner')",
            [(1, "one", "one@example.org"), (2, "two", "two@example.org")],
        )

    def contact(self, key, name, *numbers, owner=1):
        self.db.execute(
            "INSERT INTO contacts(contact_id, user_id, first_name) VALUES (?, ?, ?)",
            (key, owner, name),
        )
        self.db.executemany(
            "INSERT INTO phone_numbers(contact_id, phone_type, phone_number) VALUES (?, 'Mobile', ?)",
            [(key, number) for number in numbers],
        )

    def test_identical_records_across_owners_stay_separate(self):
        self.contact(1, "Riya", "5551234")
        self.contact(2, "Riya", "5551234", owner=2)
        self.assertEqual(candidates(self.db), [])

    def test_multiple_shared_numbers_produce_one_pair_without_writes(self):
        self.contact(1, "RIYA", "555-1234", "555-6789")
        self.contact(2, "Riya", "5551234", "5556789")
        self.db.execute("PRAGMA query_only = ON")
        self.assertEqual(candidates(self.db), [(1, 2, 1.0)])

    def test_six_digits_are_too_short(self):
        self.contact(1, "Riya", "555-123")
        self.contact(2, "Riya", "555123")
        self.assertEqual(candidates(self.db), [])

    def test_shared_household_number_requires_similar_names(self):
        self.contact(1, "Riya", "5551234")
        self.contact(2, "Alex", "5551234")
        self.assertEqual(candidates(self.db), [])

    def test_exact_matches_rank_before_fuzzy_matches(self):
        for key, name in enumerate(["Riya", "Ria", "Riya"], start=1):
            self.contact(key, name, "5551234")
        self.assertEqual(candidates(self.db), [(1, 3, 1.0), (1, 2, .857), (2, 3, .857)])
