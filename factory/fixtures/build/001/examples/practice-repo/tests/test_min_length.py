import unittest

from textkit.stats import top_words


class MinLengthTest(unittest.TestCase):
    def test_skips_short_words(self):
        self.assertEqual(top_words("a bb bb", 1, min_length=2), [("bb", 2)])

    def test_default_keeps_every_word(self):
        self.assertEqual(top_words("a a bb", 1), [("a", 2)])


if __name__ == "__main__":
    unittest.main()
