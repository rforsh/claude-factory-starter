"""Small text statistics helpers."""
from collections import Counter


def word_count(text):
    """Return how many whitespace-separated words text holds."""
    return len(text.split())


def top_words(text, n=3, min_length=1):
    """Return the n most common lowercase words as (word, count) pairs."""
    if n < 1:
        raise ValueError("top_words: n must be at least 1, got %r" % (n,))
    words = [w.strip(".,;:!?\"'()").lower() for w in text.split()]
    return Counter(w for w in words if w and len(w) >= min_length).most_common(n)


def truncate(text, limit):
    """Cut text to limit characters and add an ellipsis."""
    if limit < 1:
        raise ValueError("truncate: limit must be at least 1, got %r" % (limit,))
    return text[:limit] + "..."
