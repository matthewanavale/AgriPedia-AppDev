"""`council.py hash <spec>` (spec: "Hash", D16; acceptance "hash" bullets)."""

import tempfile
import unittest
from pathlib import Path

from helpers import FIXTURES, assert_input_error, IS_KIT, KIT_ROOT, describe, read_frontmatter_value, ref_what_hash, run_council

SAMPLE = (FIXTURES / "sample-spec.md").read_text(encoding="utf-8").replace("\r\n", "\n")
TRAP = (FIXTURES / "spec-plan-heading-trap.md").read_text(encoding="utf-8").replace("\r\n", "\n")


class HashTest(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory(prefix="council-hash-", ignore_cleanup_errors=True)
        self.dir = Path(self._tmp.name)

    def tearDown(self):
        self._tmp.cleanup()

    def hash_of(self, text: str, name="spec.md") -> str:
        path = self.dir / name
        with open(path, "w", encoding="utf-8", newline="") as fh:
            fh.write(text)
        proc = run_council(["hash", path])
        self.assertEqual(proc.returncode, 0, describe(proc))
        return proc.stdout.strip()

    def test_output_format_and_reference_value(self):
        got = self.hash_of(SAMPLE)
        self.assertRegex(got, r"^sha256:[0-9a-f]{64}$")
        self.assertEqual(got, ref_what_hash(SAMPLE))

    def test_lf_and_crlf_give_the_same_hash(self):
        self.assertEqual(self.hash_of(SAMPLE, "lf.md"), self.hash_of(SAMPLE.replace("\n", "\r\n"), "crlf.md"))

    def test_lone_cr_is_not_a_line_break(self):
        # G-COR-6: only CRLF becomes LF; a lone CR is text.
        with_lf = SAMPLE.replace("Add `GET", "Add\n`GET", 1)
        with_cr = SAMPLE.replace("Add `GET", "Add\r`GET", 1)
        self.assertNotEqual(with_cr, SAMPLE)
        self.assertNotEqual(self.hash_of(with_lf, "a.md"), self.hash_of(with_cr, "b.md"))
        self.assertEqual(self.hash_of(with_cr, "b.md"), ref_what_hash(with_cr))

    def test_trailing_whitespace_and_final_newlines_do_not_change_hash(self):
        noisy = "\n".join(line + "   " for line in SAMPLE.split("\n")) + "\n\n\n"
        self.assertEqual(self.hash_of(SAMPLE, "a.md"), self.hash_of(noisy, "b.md"))

    def test_frontmatter_change_does_not_change_hash(self):
        changed = SAMPLE.replace("atlas-rounds: 0", "atlas-rounds: 2").replace(
            "approved-by:", "approved-by: alice"
        )
        self.assertNotEqual(changed, SAMPLE)
        self.assertEqual(self.hash_of(SAMPLE, "a.md"), self.hash_of(changed, "b.md"))

    def test_plan_change_does_not_change_hash(self):
        changed = SAMPLE.replace("2. Add the test in", "2. Redlined: add the test in")
        self.assertNotEqual(changed, SAMPLE)
        self.assertEqual(self.hash_of(SAMPLE, "a.md"), self.hash_of(changed, "b.md"))

    def test_council_status_change_does_not_change_hash(self):
        changed = SAMPLE.replace("- [ ] 2 spec", "- [x] 2 spec\n- [ ] 2a spec gate")
        self.assertEqual(self.hash_of(SAMPLE, "a.md"), self.hash_of(changed, "b.md"))

    def test_ship_status_is_also_a_boundary(self):
        # rsplit: the first "## Implementation plan" line is inside a code fence.
        base = SAMPLE.rsplit("## Implementation plan\n", 1)[0]
        a = base + "## Ship status\n- [ ] one\n"
        b = base + "## Ship status\n- [x] one\n- [x] two\n"
        self.assertEqual(self.hash_of(a, "a.md"), self.hash_of(b, "b.md"))

    def test_what_change_changes_hash(self):
        changed = SAMPLE.replace("With no widgets, the count is 0.", "With no widgets, the count is null.")
        self.assertNotEqual(self.hash_of(SAMPLE, "a.md"), self.hash_of(changed, "b.md"))

    def test_boundary_heading_inside_code_fence_is_ignored(self):
        changed = SAMPLE.replace(
            "Text after the fence is still in the WHAT range.",
            "Text after the fence changed.",
        )
        self.assertNotEqual(self.hash_of(SAMPLE, "a.md"), self.hash_of(changed, "b.md"))

    def test_heading_with_text_after_it_is_not_a_boundary(self):
        changed = TRAP.replace("TRAP-LINE: this line is hashed.", "TRAP-LINE: changed.")
        self.assertNotEqual(self.hash_of(TRAP, "a.md"), self.hash_of(changed, "b.md"))
        self.assertEqual(self.hash_of(TRAP, "c.md"), ref_what_hash(TRAP))

    def test_no_what_hash_key_prints_v2(self):
        no_key = SAMPLE.replace("what-hash:\n", "")
        self.assertEqual(self.hash_of(no_key), "v2")

    def test_no_frontmatter_prints_v2(self):
        self.assertEqual(self.hash_of("# Spec: old v2 spec\n\n## What & why\nText.\n"), "v2")

    def test_empty_what_hash_key_still_gets_a_hash(self):
        self.assertIn("\nwhat-hash:\n", SAMPLE)
        self.assertRegex(self.hash_of(SAMPLE), r"^sha256:[0-9a-f]{64}$")

    def test_missing_file_is_input_error(self):
        proc = run_council(["hash", self.dir / "does-not-exist.md"])
        assert_input_error(self, proc)

    def test_no_subcommand_is_usage_error(self):
        proc = run_council([])
        self.assertEqual(proc.returncode, 2, describe(proc))


@unittest.skipUnless(IS_KIT, "kit-only: reads the kit's own spec")
class KitSpecHashTest(unittest.TestCase):
    def test_recorded_what_hash_of_this_spec_matches(self):
        spec = KIT_ROOT / "docs" / "specs" / "feat-v3-council.md"
        recorded = read_frontmatter_value(spec.read_text(encoding="utf-8"), "what-hash")
        self.assertRegex(recorded or "", r"^sha256:[0-9a-f]{64}$")
        proc = run_council(["hash", spec])
        self.assertEqual(proc.returncode, 0, describe(proc))
        self.assertEqual(proc.stdout.strip(), recorded)


if __name__ == "__main__":
    unittest.main()
