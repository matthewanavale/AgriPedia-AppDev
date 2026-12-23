"""`council.py classify` (spec: "Classify contract", D21, D22; acceptance
"diff_class", "type check", and "lenses and dropped" bullets).

Each test builds a temp git repo from the fixture adapter, makes one change
on a branch, and runs `classify --diff main --json` in that repo. The spec
file sits outside the repo, so it is not part of the diff.
"""

import json
import tempfile
import unittest
from pathlib import Path

from helpers import (
    BASE_CLAUDE_MD,
    IS_KIT,
    KIT_ROOT,
    assert_input_error,
    describe,
    project_repo,
    run_council,
    v3_spec,
)

CLASSES = ("lite", "normal", "critical")


class ClassifyCase(unittest.TestCase):
    def setUp(self):
        self.repo = project_repo()
        self._tmp = tempfile.TemporaryDirectory(prefix="council-spec-", ignore_cleanup_errors=True)
        self.spec_dir = Path(self._tmp.name)

    def tearDown(self):
        self.repo.cleanup()
        self._tmp.cleanup()

    def spec(self, **kw) -> Path:
        path = self.spec_dir / "spec.md"
        with open(path, "w", encoding="utf-8", newline="") as fh:
            fh.write(v3_spec(**kw))
        return path

    def classify(self, *, type_="chore", breaking=False, extra=()):
        spec = self.spec(type_=type_, breaking=breaking)
        proc = self.repo.council(
            "classify", "--diff", "main", "--spec", spec, "--adapter", "aidlc.toml", "--json", *extra
        )
        self.assertEqual(proc.returncode, 0, describe(proc))
        result = json.loads(proc.stdout)
        for key in ("type_checks", "surfaces", "diff_class", "lenses", "dropped"):
            self.assertIn(key, result)
        self.assertIn(str(result["diff_class"]).lower(), CLASSES)
        return result

    def change(self, files: dict, branch="work", message="change"):
        self.repo.branch(branch)
        for rel, text in files.items():
            if text is None:
                self.repo.remove(rel)
            else:
                self.repo.write(rel, text)
        self.repo.commit(message)

    def assertClass(self, result, expected):
        self.assertEqual(str(result["diff_class"]).lower(), expected, result)


class DiffClassTest(ClassifyCase):
    def test_lite_surfaces(self):
        for surface, path in (("ui", "src/ui/new.css"), ("api", "src/api/new.js"),
                              ("docs", "docs/new.md"), ("ci", ".github/workflows/x.yml"),
                              ("exports", "src/exports/new.js")):
            with self.subTest(surface=surface):
                self.tearDown()
                self.setUp()
                self.change({path: "x\n"})
                result = self.classify(type_="chore")
                self.assertClass(result, "lite")
                self.assertIn(surface, result["surfaces"])

    def test_critical_surfaces(self):
        for surface, path in (("data", "db/migrations/001_init.sql"),
                              ("auth", "src/auth/login.js"),
                              ("infra", "infra/main.tf")):
            with self.subTest(surface=surface):
                self.tearDown()
                self.setUp()
                self.change({path: "x\n"})
                result = self.classify(type_="chore")
                self.assertClass(result, "critical")
                self.assertIn(surface, result["surfaces"])

    def test_ask_first_path_is_critical(self):
        self.change({"src/billing/invoice.js": "x\n"})
        self.assertClass(self.classify(type_="chore"), "critical")

    def test_gate_file_change_is_normal(self):
        self.change({"aidlc.toml": self.repo.read("aidlc.toml") + "# a comment\n"})
        self.assertClass(self.classify(type_="chore"), "normal")

    def test_deleted_line_under_rule_heading_is_critical(self):
        self.change({"CLAUDE.md": BASE_CLAUDE_MD.replace("- Never commit secrets.\n", "")})
        self.assertClass(self.classify(type_="chore"), "critical")

    def test_gitattributes_no_diff_does_not_hide_a_deleted_rule(self):
        # G-OPS-8: `CLAUDE.md -diff` makes git show the file as binary; the
        # classifier must still see the deleted rule line.
        self.change({".gitattributes": "CLAUDE.md -diff\n",
                     "CLAUDE.md": BASE_CLAUDE_MD.replace("- Never commit secrets.\n", "")})
        self.assertClass(self.classify(type_="chore"), "critical")

    def test_deleted_line_outside_rule_heading_is_normal(self):
        self.change({"CLAUDE.md": BASE_CLAUDE_MD.replace("- Note two.\n", "")})
        self.assertClass(self.classify(type_="chore"), "normal")

    def test_added_line_under_rule_heading_is_normal(self):
        self.change({"CLAUDE.md": BASE_CLAUDE_MD.replace(
            "- Never commit secrets.\n", "- Never commit secrets.\n- Never skip CI.\n")})
        self.assertClass(self.classify(type_="chore"), "normal")

    def test_deleted_line_in_test_file_is_normal(self):
        self.change({"tests/app.test.js": "test('a', () => {});\n"})
        self.assertClass(self.classify(type_="test"), "normal")

    def test_added_line_in_test_file_is_lite(self):
        self.change({"tests/app.test.js": "test('a', () => {});\ntest('b', () => {});\ntest('c', () => {});\n"})
        self.assertClass(self.classify(type_="test"), "lite")

    def test_breaking_true_raises_lite_type_to_normal(self):
        self.change({"docs/guide.md": "# Guide\n\nLine one changed.\n"})
        self.assertClass(self.classify(type_="docs", breaking=False), "lite")
        self.assertClass(self.classify(type_="docs", breaking=True), "normal")

    def test_chore_touching_manifest_is_normal(self):
        self.change({"package.json": '{"name": "fixture", "dependencies": {"x": "1.0.0"}}\n'})
        self.assertClass(self.classify(type_="chore"), "normal")

    def test_type_minimums(self):
        self.change({"docs/guide.md": "# Guide\n\nLine one changed.\n"})
        for type_, expected in (("feat", "normal"), ("fix", "normal"), ("refactor", "normal"),
                                ("perf", "normal"), ("ci", "normal"), ("chore", "lite"),
                                ("docs", "lite"), ("test", "lite"), ("revert", "lite")):
            with self.subTest(type=type_):
                self.assertClass(self.classify(type_=type_), expected)

    def test_plan_mode_classifies_a_file_list(self):
        plan = self.spec_dir / "files.txt"
        plan.write_text("src/auth/login.js\ndocs/guide.md\n", encoding="utf-8")
        spec = self.spec(type_="chore")
        proc = self.repo.council("classify", "--plan", plan, "--spec", spec, "--adapter", "aidlc.toml", "--json")
        self.assertEqual(proc.returncode, 0, describe(proc))
        result = json.loads(proc.stdout)
        self.assertClass(result, "critical")
        self.assertIn("auth", result["surfaces"])
        self.assertIn("docs", result["surfaces"])


class TypeCheckTest(ClassifyCase):
    NOT_DECIDABLE = ("perf", "refactor", "fix", "feat", "chore")

    def checks(self, **kw):
        return self.classify(**kw)["type_checks"]

    def test_q1_revert_without_merge_commit(self):
        self.change({"src/api/app.js": "export const app = 2;\n"}, message='Revert "feat: set app to 1"')
        self.assertIs(self.checks(type_="revert")["revert"], True)

    def test_q1_revert_with_merge_commit_in_range(self):
        self.change({"src/api/app.js": "export const app = 2;\n"}, message='Revert "feat: set app to 1"')
        self.repo.checkout("main")
        self.repo.write("docs/other.md", "other\n")
        self.repo.commit("docs: other change on main")
        self.repo.checkout("work")
        self.repo.git("merge", "-q", "--no-ff", "-m", "Merge branch 'main' into work", "main")
        self.assertIs(self.checks(type_="revert")["revert"], True)

    def test_q1_rejects_a_non_revert_commit(self):
        self.change({"src/api/app.js": "export const app = 2;\n"}, message='Revert "feat: set app to 1"')
        self.repo.write("src/api/extra.js", "x\n")
        self.repo.commit("feat: sneak in a change")
        self.assertIs(self.checks(type_="revert")["revert"], False)

    def test_q1_revert_with_spec_and_review_commits(self):
        # D33: commits that change only docs/specs/** and docs/reviews/** are skipped.
        self.change({"docs/specs/revert-app.md": "spec\n"}, message="docs(spec): revert app")
        self.repo.write("src/api/app.js", "export const app = 2;\n")
        self.repo.commit('Revert "feat: set app to 1"')
        self.repo.write("docs/reviews/revert-app-argus-correctness.md", "PASS\n")
        self.repo.commit("docs(reviews): argus for revert-app")
        self.assertIs(self.checks(type_="revert")["revert"], True)

    def test_q1_only_spec_and_review_commits_is_false(self):
        self.change({"docs/specs/revert-app.md": "spec\n"}, message="docs(spec): revert app")
        self.repo.write("docs/reviews/revert-app-argus-correctness.md", "PASS\n")
        self.repo.commit("docs(reviews): argus for revert-app")
        self.assertIs(self.checks(type_="revert")["revert"], False)

    def test_q1_spec_commit_that_also_changes_code_is_not_skipped(self):
        self.change({"docs/specs/revert-app.md": "spec\n", "src/api/extra.js": "x\n"},
                    message="docs(spec): revert app")
        self.repo.write("src/api/app.js", "export const app = 2;\n")
        self.repo.commit('Revert "feat: set app to 1"')
        self.assertIs(self.checks(type_="revert")["revert"], False)

    def test_q2_docs(self):
        self.change({"docs/guide.md": "changed\n"})
        self.assertIs(self.checks(type_="docs")["docs"], True)
        self.repo.write("src/api/app.js", "changed\n")
        self.repo.commit("code too")
        self.assertIs(self.checks(type_="docs")["docs"], False)

    def test_q2_gate_file_is_never_docs(self):
        # docs/rubrics/** matches both [types] docs and [gate_files] globs.
        self.change({"docs/rubrics/security.md": "# Security rubric\n"})
        self.assertIs(self.checks(type_="docs")["docs"], False)

    def test_q3_test(self):
        self.change({"tests/new.test.js": "test('n', () => {});\n"})
        self.assertIs(self.checks(type_="test")["test"], True)
        self.repo.write("src/api/app.js", "changed\n")
        self.repo.commit("code too")
        self.assertIs(self.checks(type_="test")["test"], False)

    def test_q4_ci(self):
        self.change({".github/workflows/x.yml": "name: x\n"})
        self.assertIs(self.checks(type_="ci")["ci"], True)
        self.repo.write("src/api/app.js", "changed\n")
        self.repo.commit("code too")
        self.assertIs(self.checks(type_="ci")["ci"], False)

    def test_q5_to_q9_are_not_decidable_from_paths(self):
        self.change({"src/api/app.js": "changed\n"})
        checks = self.checks(type_="feat")
        for type_ in self.NOT_DECIDABLE:
            with self.subTest(type=type_):
                value = checks[type_]
                self.assertNotIsInstance(value, bool)
                self.assertIn("not decidable", str(value).lower())


class LensTest(ClassifyCase):
    def test_lenses_come_from_touched_surfaces(self):
        self.change({"src/api/new.js": "x\n"})
        result = self.classify(type_="feat")  # Normal, cap 4
        self.assertEqual(set(result["lenses"]), {"security", "correctness"})
        self.assertEqual(list(result["dropped"]), [])

    def test_over_cap_drops_in_priority_order(self):
        # chore = Lite (cap 2). ui gives a11y, ux, ui; docs gives docs-accuracy.
        self.change({"src/ui/new.css": "x\n", "docs/new.md": "x\n"})
        result = self.classify(type_="chore")
        self.assertClass(result, "lite")
        self.assertEqual(set(result["lenses"]), {"a11y", "ux"})
        self.assertEqual(set(result["dropped"]), {"ui", "docs-accuracy"})

    def test_correctness_outranks_advisory_lenses(self):
        self.change({"src/api/new.js": "x\n", "src/ui/new.css": "x\n"})
        result = self.classify(type_="chore")  # Lite, cap 2
        self.assertEqual(set(result["lenses"]), {"security", "correctness"})
        self.assertEqual(set(result["dropped"]), {"a11y", "ux", "ui"})

    def test_critical_lenses_are_never_dropped(self):
        # Three critical lenses on Lite surfaces, cap 2: all three stay.
        self.change({"src/api/new.js": "x\n", ".github/workflows/x.yml": "x\n",
                     "src/exports/new.js": "x\n"})
        result = self.classify(type_="chore")
        self.assertClass(result, "lite")
        self.assertEqual(set(result["lenses"]), {"security", "ops-safety", "data-safety"})
        self.assertEqual(set(result["dropped"]), {"correctness"})

    def test_critical_class_keeps_every_relevant_lens(self):
        self.change({"src/auth/login.js": "x\n", "src/ui/new.css": "x\n", "docs/new.md": "x\n",
                     "src/api/new.js": "x\n"})
        result = self.classify(type_="feat")
        self.assertClass(result, "critical")
        self.assertEqual(set(result["lenses"]),
                         {"security", "correctness", "a11y", "ux", "ui", "docs-accuracy"})
        self.assertEqual(list(result["dropped"]), [])


@unittest.skipUnless(IS_KIT, "kit-only: classifies with the kit's two real adapters")
class RealAdapterClassTest(unittest.TestCase):
    """D29 and G-OPS-3: CODEOWNERS and every workflow file are gate files."""

    def classify_plan(self, adapter, paths):
        with tempfile.TemporaryDirectory(prefix="council-plan-", ignore_cleanup_errors=True) as tmp:
            plan = Path(tmp) / "files.txt"
            plan.write_text("\n".join(paths) + "\n", encoding="utf-8")
            proc = run_council(["classify", "--plan", plan, "--adapter", KIT_ROOT / adapter, "--json"])
        self.assertEqual(proc.returncode, 0, describe(proc))
        return json.loads(proc.stdout)

    def test_codeowners_change_is_at_least_normal(self):
        for adapter in ("aidlc.toml", "aidlc.kit.toml"):
            with self.subTest(adapter=adapter):
                result = self.classify_plan(adapter, [".github/CODEOWNERS"])
                self.assertIn(str(result["diff_class"]).lower(), ("normal", "critical"), result)
                self.assertIn("gate-files", result["surfaces"])

    def test_any_workflow_change_is_at_least_normal(self):
        for adapter in ("aidlc.toml", "aidlc.kit.toml"):
            with self.subTest(adapter=adapter):
                result = self.classify_plan(adapter, [".github/workflows/deploy.yml"])
                self.assertIn(str(result["diff_class"]).lower(), ("normal", "critical"), result)
                self.assertIn("gate-files", result["surfaces"])


class ClassifyInputTest(unittest.TestCase):
    def test_bad_adapter_is_input_error(self):
        repo = project_repo()
        try:
            proc = run_council(["classify", "--diff", "main", "--adapter", "missing.toml", "--json"], cwd=repo.path)
            assert_input_error(self, proc)
        finally:
            repo.cleanup()


if __name__ == "__main__":
    unittest.main()
