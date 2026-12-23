"""Canary for the `[tests] exclude` rule.

This file is under tests/council/fixtures/, which the kit adapter excludes
from test discovery. If `tests/council.sh` ever discovers it, this test
fails and the suite fails.
"""

import unittest


class ExcludedFixtureCanary(unittest.TestCase):
    def test_excluded_fixture_was_discovered(self):
        self.fail("tests/council.sh discovered a test under [tests] exclude")


if __name__ == "__main__":
    unittest.main()
