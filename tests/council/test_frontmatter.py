"""Frontmatter subset parser (spec: "Frontmatter subset", Atlas r2 A13).

A value is a plain string, true/false, an integer, or a flow list [a, b, c]
of plain strings. Anything else is an input error: exit code 2.
The parser is reached through `hash` (which must find the `what-hash` key).
"""

import tempfile
import unittest
from pathlib import Path

from helpers import assert_input_error, describe, run_council

BODY = "\n# Spec\n\n## What & why\nText.\n\n## Implementation plan\nPlan.\n"


class FrontmatterTest(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory(prefix="council-fm-", ignore_cleanup_errors=True)
        self.dir = Path(self._tmp.name)

    def tearDown(self):
        self._tmp.cleanup()

    def run_hash(self, frontmatter_lines: str):
        path = self.dir / "spec.md"
        with open(path, "w", encoding="utf-8", newline="") as fh:
            fh.write("---\n" + frontmatter_lines + "---\n" + BODY)
        return run_council(["hash", path])

    def test_every_allowed_value_kind_parses(self):
        proc = self.run_hash(
            "type: feat\n"
            "class: Critical\n"
            "surfaces: [gate-files, ci, docs]\n"
            "empty-list: []\n"
            "breaking: false\n"
            "other-flag: true\n"
            "atlas-rounds: 2\n"
            "what-hash:\n"
            "approved-by: matthewanavale\n"
            "approved-commit: 100d9ed\n"
            "regression-test: tests/app.test.js\n"
        )
        self.assertEqual(proc.returncode, 0, describe(proc))
        self.assertRegex(proc.stdout.strip(), r"^sha256:[0-9a-f]{64}$")

    def test_approval_fields_stay_strings(self):
        # G-COR-3: an all-digit approved-commit keeps its leading zero.
        import importlib.util
        from helpers import COUNCIL

        spec = importlib.util.spec_from_file_location("council_under_test", COUNCIL)
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        fm, _ = module.parse_frontmatter(
            "---\napproved-commit: 0123456\napproved-by: 1234\nwhat-hash: 99\natlas-rounds: 2\n---\n"
        )
        self.assertEqual(fm["approved-commit"], "0123456")
        self.assertEqual(fm["approved-by"], "1234")
        self.assertEqual(fm["what-hash"], "99")
        self.assertEqual(fm["atlas-rounds"], 2)

    def test_flow_mapping_is_rejected(self):
        proc = self.run_hash("what-hash:\nsurfaces: {api: true}\n")
        assert_input_error(self, proc)

    def test_block_list_is_rejected(self):
        proc = self.run_hash("what-hash:\nsurfaces:\n  - api\n  - docs\n")
        assert_input_error(self, proc)

    def test_nested_flow_list_is_rejected(self):
        proc = self.run_hash("what-hash:\nsurfaces: [api, [docs]]\n")
        assert_input_error(self, proc)

    def test_line_without_key_is_rejected(self):
        proc = self.run_hash("what-hash:\nthis line has no colon\n")
        assert_input_error(self, proc)

    def test_unclosed_frontmatter_is_rejected(self):
        path = self.dir / "spec.md"
        with open(path, "w", encoding="utf-8", newline="") as fh:
            fh.write("---\ntype: feat\nwhat-hash:\n\n# Spec\n\n## What & why\nText.\n")
        proc = run_council(["hash", path])
        assert_input_error(self, proc)


if __name__ == "__main__":
    unittest.main()
