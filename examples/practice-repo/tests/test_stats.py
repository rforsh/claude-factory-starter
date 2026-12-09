import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

from textkit.stats import top_words, truncate, word_count  # noqa: E402


class WordCount(unittest.TestCase):
    def test_counts_words(self):
        self.assertEqual(word_count("one two  three"), 3)

    def test_empty_is_zero(self):
        self.assertEqual(word_count(""), 0)


class TopWords(unittest.TestCase):
    def test_orders_by_count(self):
        self.assertEqual(top_words("a b a c a b", 2), [("a", 3), ("b", 2)])

    def test_ignores_case_and_punctuation(self):
        self.assertEqual(top_words("Go, go! GO.", 1), [("go", 3)])

    def test_rejects_zero(self):
        with self.assertRaises(ValueError):
            top_words("a", 0)


class Truncate(unittest.TestCase):
    def test_cuts_long_text(self):
        self.assertEqual(truncate("abcdefgh", 3), "abc...")

    def test_rejects_zero_limit(self):
        with self.assertRaises(ValueError):
            truncate("abc", 0)


if __name__ == "__main__":
    unittest.main()
