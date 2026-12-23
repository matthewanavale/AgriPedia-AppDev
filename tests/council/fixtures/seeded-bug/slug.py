"""Seeded-bug fixture for the Crew `repro` mode (spec Part 5 acceptance).

This file has one known bug, on purpose. Do not fix it here: the fixture
exists so that Crew `repro` mode can write a failing test for it.
"""


def slugify(title: str) -> str:
    """Return a URL slug: lowercase words joined by single hyphens."""
    words = title.lower().split(" ")
    return "-".join(words)
