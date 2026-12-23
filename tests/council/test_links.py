"""`council.py links <files>` and the "every file in Scope exists" check
(spec: Part 2 `links`; acceptance "Every file listed in Scope exists; every
relative link in changed Markdown files resolves", Atlas r2 A18).
"""

import os
import subprocess
import tempfile
import unittest
from pathlib import Path

from helpers import IS_KIT, KIT_ROOT, assert_fail, describe, run_council

# Every file the spec's "Scope" section names (Parts 1-8).
SCOPE_FILES = [
    # Part 1
    ".claude/skills/convene/SKILL.md",
    ".qoder/skills/convene/SKILL.md",
    ".codex/prompts/convene.md",
    "docs/specs/_TEMPLATE-v3.md",
    "docs/COUNCIL.md",
    "CLAUDE.md",
    "AGENTS.md",
    "docs/AGENTIC-ROADMAP.md",
    "docs/AI-DLC-NOTE.md",
    "README.md",
    "ONBOARDING.md",
    "docs/WORKFLOW-TEMPLATE.md",
    "docs/council/README.md",
    "docs/council/ROADMAP.md",
    "docs/council/agents/README.md",
    "tests/convene-template.sh",
    # Part 2
    "aidlc.toml",
    "aidlc.kit.toml",
    "scripts/council.py",
    "tests/council.sh",
    ".github/workflows/kit.yml",
    ".github/workflows/ci.yml",
    "RULESET.md",
    ".github/CODEOWNERS",
    # Part 3
    ".claude/agents/council-atlas.md",
    "docs/reviews/_ATLAS-TEMPLATE.md",
    # Part 4
    ".claude/agents/council-argus.md",
    "docs/rubrics/security.md",
    "docs/rubrics/a11y.md",
    "docs/rubrics/ux.md",
    "docs/rubrics/ui.md",
    "docs/rubrics/correctness.md",
    "docs/rubrics/data-safety.md",
    "docs/rubrics/ops-safety.md",
    "docs/rubrics/docs-accuracy.md",
    "docs/UI-GUIDELINES.md",
    "docs/reviews/_ARGUS-TEMPLATE.md",
    ".github/pull_request_template.md",
    # Part 5
    ".claude/agents/council-crew.md",
    "docs/reviews/_REPRO-TEMPLATE.md",
    # Part 6
    "docs/HOTFIX.md",
    # Part 7
    ".claude/skills/audit/SKILL.md",
    ".qoder/skills/audit/SKILL.md",
    ".codex/prompts/audit.md",
    "docs/audit/_TEMPLATE.md",
    "docs/audit/README.md",
    # Part 8
    "docs/MIGRATING-V2-V3.md",
    "docs/reviews/LOG.md",
]

BASE_REF = os.environ.get("COUNCIL_TEST_BASE", "origin/main")


class LinksCommandTest(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory(prefix="council-links-", ignore_cleanup_errors=True)
        self.dir = Path(self._tmp.name)
        (self.dir / "sub").mkdir()
        (self.dir / "target.md").write_text("# Target\n\n## Section\n", encoding="utf-8")
        (self.dir / "sub" / "deep.md").write_text("# Deep\n", encoding="utf-8")

    def tearDown(self):
        self._tmp.cleanup()

    def links(self, text, name="doc.md"):
        path = self.dir / name
        path.write_text(text, encoding="utf-8")
        return run_council(["links", path])

    def test_good_relative_links_pass(self):
        proc = self.links("[t](target.md) and [d](sub/deep.md) and [dir](sub/) and [s](target.md#section)\n")
        self.assertEqual(proc.returncode, 0, describe(proc))

    def test_parent_relative_link_passes(self):
        proc = self.links("[up](../target.md)\n", name="sub/up.md")
        self.assertEqual(proc.returncode, 0, describe(proc))

    def test_broken_relative_link_fails_and_is_named(self):
        proc = self.links("[ok](target.md)\n[bad](missing/nothing.md)\n")
        assert_fail(self, proc)
        self.assertIn("missing/nothing.md", proc.stdout + proc.stderr)

    def test_external_and_anchor_links_are_ignored(self):
        proc = self.links(
            "[w](https://example.com/x.md) [h](http://example.com) [m](mailto:a@example.com) [a](#local)\n"
        )
        self.assertEqual(proc.returncode, 0, describe(proc))

    def test_target_with_balanced_parentheses_resolves(self):
        # G-COR-7: a `)` inside the target must not cut it short.
        (self.dir / "notes (draft).md").write_text("# Draft\n", encoding="utf-8")
        proc = self.links("[d](notes%20(draft).md) and [d2](<notes (draft).md>)\n")
        self.assertEqual(proc.returncode, 0, describe(proc))
        proc = self.links("[d](nothing%20(draft).md)\n", name="bad.md")
        assert_fail(self, proc)
        self.assertIn("nothing%20(draft).md", proc.stdout)

    def test_link_with_wrong_case_fails_on_every_os(self):
        # G-COR-7: Linux CI is case-sensitive; Windows and macOS are not.
        proc = self.links("[t](Target.md) and [d](SUB/deep.md)\n")
        assert_fail(self, proc)
        self.assertIn("Target.md", proc.stdout)
        self.assertIn("SUB/deep.md", proc.stdout)

    def test_any_broken_file_fails_the_whole_run(self):
        good = self.dir / "good.md"
        good.write_text("[t](target.md)\n", encoding="utf-8")
        bad = self.dir / "bad.md"
        bad.write_text("[x](nope.md)\n", encoding="utf-8")
        proc = run_council(["links", good, bad])
        assert_fail(self, proc)


@unittest.skipUnless(IS_KIT, "kit-only: reads the kit's own files")
class KitScopeTest(unittest.TestCase):
    def test_every_scope_file_exists(self):
        missing = [f for f in SCOPE_FILES if not (KIT_ROOT / f).is_file()]
        self.assertEqual(missing, [], "files listed in the spec Scope are missing")

    def test_council_docs_links_resolve(self):
        proc = run_council(["links", KIT_ROOT / "docs/council/README.md", KIT_ROOT / "docs/council/ROADMAP.md"])
        self.assertEqual(proc.returncode, 0, describe(proc))

    def test_links_in_changed_markdown_resolve(self):
        diff = subprocess.run(
            ["git", "diff", "--name-only", "--diff-filter=AMR", BASE_REF, "--", "*.md"],
            cwd=KIT_ROOT, capture_output=True, text=True,
        )
        self.assertEqual(diff.returncode, 0, f"cannot diff against {BASE_REF}: {diff.stderr}")
        changed = [KIT_ROOT / p for p in diff.stdout.splitlines() if (KIT_ROOT / p).is_file()]
        self.assertTrue(changed, "no changed Markdown files found")
        proc = run_council(["links", *changed])
        self.assertEqual(proc.returncode, 0, describe(proc))


if __name__ == "__main__":
    unittest.main()
