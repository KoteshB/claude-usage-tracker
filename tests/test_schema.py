"""Eval case P8: the schema shortens skill arguments longer than 120 characters."""

import sqlite3
import string
import unittest
from pathlib import Path

SCHEMA = Path(__file__).resolve().parent.parent / "schema.sql"


def made_up_text(length):
    """Return text that varies along its length, so a wrong cut is detected."""
    alphabet = string.ascii_letters + string.digits
    return "".join(alphabet[i % len(alphabet)] for i in range(length))


class ShortenSkillArgumentsTest(unittest.TestCase):
    def setUp(self):
        self.db = sqlite3.connect(":memory:")
        self.addCleanup(self.db.close)
        self.db.executescript(SCHEMA.read_text(encoding="utf-8"))

    def insert(self, args):
        cursor = self.db.execute(
            "INSERT INTO skill_runs (session_id, at, args_masked) VALUES (?, ?, ?)",
            ("test-session", "2026-01-01T00:00:00Z", args),
        )
        return cursor.lastrowid

    def update(self, row_id, args):
        self.db.execute(
            "UPDATE skill_runs SET args_masked = ? WHERE id = ?", (args, row_id)
        )

    def stored(self, row_id):
        query = "SELECT args_masked FROM skill_runs WHERE id = ?"
        return self.db.execute(query, (row_id,)).fetchone()[0]

    def test_insert_of_120_characters_is_unchanged(self):
        args = made_up_text(120)
        self.assertEqual(self.stored(self.insert(args)), args)

    def test_insert_of_121_characters_is_shortened(self):
        args = made_up_text(121)
        self.assertEqual(self.stored(self.insert(args)), "too long: " + args[:100])

    def test_update_to_120_characters_is_unchanged(self):
        args = made_up_text(120)
        row_id = self.insert("short")
        self.update(row_id, args)
        self.assertEqual(self.stored(row_id), args)

    def test_update_to_121_characters_is_shortened(self):
        args = made_up_text(121)
        row_id = self.insert("short")
        self.update(row_id, args)
        self.assertEqual(self.stored(row_id), "too long: " + args[:100])


if __name__ == "__main__":
    unittest.main()
