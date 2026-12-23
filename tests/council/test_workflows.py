"""Static checks of `.github/workflows/kit.yml` and the `council` job in
`ci.yml` (spec: D8, D10, D19, "CI details"; the two workflow acceptance
bullets). Text checks only: the standard library has no YAML parser.

The step that runs `check` has `id: council-check` in both workflows.
test_base_ref.py runs that step.
"""

import os
import re
import subprocess
import unittest

from helpers import IS_KIT, KIT_ROOT
from test_base_ref import extract_step

WORKFLOWS = KIT_ROOT / ".github" / "workflows"
BASE_REF = os.environ.get("COUNCIL_TEST_BASE", "origin/main")
PUSH_TRIGGER = re.compile(r"^\s+push:", re.M)
BOOTSTRAP = "BOOTSTRAP: head council.py used — reviewer must clear"
PR_BODY_ENV = re.compile(r"^\s*PR_BODY:\s*\$\{\{\s*github\.event\.pull_request\.body\s*\}\}\s*$")


def read(name):
    path = WORKFLOWS / name
    if not path.is_file():
        raise AssertionError(f"{path} is missing")
    return path.read_text(encoding="utf-8").replace("\r\n", "\n")


def top_block(text, key):
    """Lines of a top-level YAML key, for example `on:`."""
    out, inside = [], False
    for line in text.split("\n"):
        if re.match(rf"^{re.escape(key)}:", line):
            inside = True
            out.append(line)
            continue
        if inside:
            if line and not line[0].isspace() and not line.startswith("#"):
                break
            out.append(line)
    if not out:
        raise AssertionError(f"no top-level `{key}:` block")
    return "\n".join(out)


def job_block(text, job):
    """Lines of one job under `jobs:` (jobs are indented two spaces)."""
    jobs = top_block(text, "jobs").split("\n")
    out, inside = [], False
    for line in jobs:
        if re.match(rf"^  {re.escape(job)}:\s*$", line):
            inside = True
            out.append(line)
            continue
        if inside:
            if re.match(r"^  [A-Za-z0-9_-]+:\s*$", line):
                break
            out.append(line)
    if not out:
        raise AssertionError(f"no job `{job}`")
    return "\n".join(out)


def job_if(block):
    m = re.search(r"^    if:\s*(.+)$", block, re.M)
    return m.group(1) if m else ""


@unittest.skipUnless(IS_KIT, "kit-only: reads the kit's own workflows")
class KitWorkflowTest(unittest.TestCase):
    def setUp(self):
        self.text = read("kit.yml")

    def test_has_both_jobs(self):
        self.assertTrue(job_block(self.text, "kit-test"))
        self.assertTrue(job_block(self.text, "kit-council"))

    def test_triggers_on_pull_requests_to_main_and_v3_council_only(self):
        on = top_block(self.text, "on")
        self.assertIn("pull_request", on)
        branches = re.search(r"^\s+branches:\s*\[([^\]]*)\]", on, re.M)
        self.assertIsNotNone(branches, "no `branches: [...]` list under `on:`")
        self.assertEqual(sorted(b.strip() for b in branches.group(1).split(",")), ["main", "v3-council"])
        # The sample proves that the pattern finds a `push:` trigger under `on:`.
        self.assertRegex("on:\n  pull_request:\n  push:\n", PUSH_TRIGGER)
        self.assertNotRegex(on, PUSH_TRIGGER, "check must not run on push (D19)")
        self.assertNotIn("pull_request_target", on)

    def test_trigger_types_include_edited(self):
        on = top_block(self.text, "on")
        for kind in ("opened", "synchronize", "reopened", "edited"):
            self.assertRegex(on, rf"\b{kind}\b")

    def test_full_history_checkout(self):
        for job in ("kit-test", "kit-council"):
            with self.subTest(job=job):
                self.assertRegex(job_block(self.text, job), r"fetch-depth:\s*0\b")

    def test_kit_test_runs_the_shell_tests(self):
        block = job_block(self.text, "kit-test")
        for script in ("tests/ci-template.sh", "tests/readme-workflow.sh",
                       "tests/workflow-guide.sh", "tests/convene-template.sh"):
            self.assertIn(f"bash {script}", block)

    def test_kit_council_runs_tests_and_check_with_kit_adapter(self):
        block = job_block(self.text, "kit-council")
        self.assertIn("bash tests/council.sh", block)
        self.assertIn("id: council-check", block)
        self.assertIn("aidlc.kit.toml", block)
        self.assertIn("actions/setup-python", block)
        self.assertRegex(block, r"python-version:\s*['\"]?3\.11\b")

    def test_check_reads_base_branch_with_bootstrap_fallback(self):
        block = job_block(self.text, "kit-council")
        self.assertIn("github.base_ref", block)
        self.assertIn(BOOTSTRAP, block)
        self.assertIn("GITHUB_STEP_SUMMARY", block)


class PrBodyOnlyThroughEnvMixin:
    def assert_pr_body_only_in_env(self, text):
        hits = [ln for ln in text.split("\n") if "github.event.pull_request.body" in ln]
        self.assertTrue(hits, "the PR body must reach the script through env: PR_BODY")
        for ln in hits:
            self.assertRegex(ln, PR_BODY_ENV, "PR body used outside an env: PR_BODY line")


@unittest.skipUnless(IS_KIT, "kit-only")
class PrBodyTest(unittest.TestCase, PrBodyOnlyThroughEnvMixin):
    def test_kit_yml(self):
        self.assert_pr_body_only_in_env(read("kit.yml"))

    def test_ci_yml(self):
        self.assert_pr_body_only_in_env(read("ci.yml"))


@unittest.skipUnless(IS_KIT, "kit-only: compares ci.yml with the base branch")
class TemplateCiCouncilJobTest(unittest.TestCase):
    def setUp(self):
        self.text = read("ci.yml")
        self.block = job_block(self.text, "council")

    def test_job_is_skipped_only_in_the_kit_repository(self):
        cond = job_if(self.block)
        self.assertRegex(cond, r"github\.repository\s*!=\s*'matthewanavale/aidlc-ship'")
        # D10: skip by repository name, never by a file test (fail open).
        self.assertNotIn("hashFiles", cond)
        self.assertNotIn("aidlc.kit.toml", cond)

    def test_job_uses_template_adapter_and_base_copy(self):
        self.assertIn("id: council-check", self.block)
        self.assertIn("aidlc.toml", self.block)
        self.assertNotIn("aidlc.kit.toml", self.block)
        self.assertRegex(self.block, r"fetch-depth:\s*0\b")
        self.assertIn("github.base_ref", self.block)
        self.assertIn(BOOTSTRAP, self.block)

    def test_triggers_unchanged_from_base(self):
        base = subprocess.run(
            ["git", "show", f"{BASE_REF}:.github/workflows/ci.yml"],
            cwd=KIT_ROOT, capture_output=True, text=True, encoding="utf-8",
        )
        self.assertEqual(base.returncode, 0, base.stderr)
        self.assertEqual(top_block(self.text, "on"), top_block(base.stdout.replace("\r\n", "\n"), "on"))


WORKFLOW_CHANGED = "WORKFLOW CHANGED — reviewer must clear"
AUTHOR_ENV = re.compile(r"^\s*PR_AUTHOR:\s*\$\{\{\s*github\.event\.pull_request\.user\.login\s*\}\}\s*$", re.M)
HEAD_REPO_ENV = re.compile(
    r"^\s*HEAD_REPO:\s*\$\{\{\s*github\.event\.pull_request\.head\.repo\.full_name\s*\}\}\s*$", re.M)


@unittest.skipUnless(IS_KIT, "kit-only: reads the kit's own workflows")
class CouncilJobInputsTest(unittest.TestCase):
    """D29, D35, G-SEC-4, G-OPS-2, G-OPS-6 in both Council jobs."""

    BLOCKS = (("kit.yml", "kit-council"), ("ci.yml", "council"))

    def blocks(self):
        for name, job in self.BLOCKS:
            yield name, job_block(read(name), job)

    def test_author_and_repos_reach_check_through_env(self):
        for name, block in self.blocks():
            with self.subTest(workflow=name):
                self.assertRegex(block, AUTHOR_ENV)
                self.assertRegex(block, HEAD_REPO_ENV)
                self.assertIn('--author "$PR_AUTHOR"', block)
                self.assertIn('--head-repo "$HEAD_REPO"', block)
                self.assertIn('--base-repo "$BASE_REPO"', block)
                for ln in block.split("\n"):
                    if "github.event.pull_request.user.login" in ln:
                        self.assertRegex(ln, AUTHOR_ENV, "author used outside env: PR_AUTHOR")

    def test_checkout_is_the_pull_request_head(self):
        # G-OPS-6: the spec names the head commit as pull_request.head.sha.
        for name, block in self.blocks():
            with self.subTest(workflow=name):
                self.assertRegex(block, r"ref:\s*\$\{\{\s*github\.event\.pull_request\.head\.sha\s*\}\}")

    def test_workflow_changed_step_exists(self):
        for name, block in self.blocks():
            with self.subTest(workflow=name):
                self.assertIn("id: council-workflow-changed", block)
                self.assertIn(WORKFLOW_CHANGED, block)

    def test_regression_step_installs_deps_and_rejects_missing_commands(self):
        # G-OPS-2: install project deps in the head and the base worktree, and
        # treat exit 126/127 (command not runnable) as an error, never as `fail`.
        for name, _ in self.BLOCKS:
            with self.subTest(workflow=name):
                env, script = extract_step(read(name), "council-regression")
                self.assertIn("npm ci", script)
                self.assertIn('"$tree"', script)
                self.assertIn("127", script)
                self.assertIn("126", script)


@unittest.skipUnless(IS_KIT, "kit-only: reads the kit's own files")
class GateOwnershipTest(unittest.TestCase):
    """D29: CODEOWNERS, RULESET, the PR template, and docs/COUNCIL.md."""

    def text(self, rel):
        path = KIT_ROOT / rel
        self.assertTrue(path.is_file(), f"{rel} is missing")
        return path.read_text(encoding="utf-8").replace("\r\n", "\n")

    def test_codeowners_lists_the_gate_paths(self):
        owners = {}
        for ln in self.text(".github/CODEOWNERS").split("\n"):
            ln = ln.strip()
            if ln and not ln.startswith("#"):
                pattern, *names = ln.split()
                owners[pattern] = names
        for pattern in ("/.github/workflows/", "/scripts/council.py", "/aidlc.toml",
                        "/aidlc.kit.toml", "/RULESET.md", "/.github/CODEOWNERS"):
            with self.subTest(pattern=pattern):
                self.assertIn(pattern, owners)
                self.assertIn("@matthewanavale", owners[pattern])

    def test_ruleset_requires_code_owner_review(self):
        text = self.text("RULESET.md")
        # The GitHub ruleset setting, by its UI label and its API name, in
        # both rulesets (the default branch and the integration branch).
        self.assertGreaterEqual(text.count("Require review from Code Owners"), 2)
        self.assertRegex(text, r"require_code_owner_review[`\s:=]*true")

    def test_pr_template_has_the_workflow_item(self):
        text = self.text(".github/pull_request_template.md")
        self.assertIn("changes a workflow or the gate script", text)
        self.assertIn("WORKFLOW CHANGED", text)

    def test_council_doc_states_the_d8_limit_and_solo_risk(self):
        text = self.text("docs/COUNCIL.md")
        self.assertIn("runs the workflow file from the pull request", text)
        self.assertIn("WORKFLOW CHANGED", text)
        self.assertRegex(text, r"(?i)solo")
        self.assertIn("pull_request_target", text)

    def test_gitattributes_is_a_gate_file(self):
        # G-OPS-8: .gitattributes can hide diffs, so it is owned and visible.
        self.assertIn("/.gitattributes", self.text(".github/CODEOWNERS"))
        for name in ("aidlc.toml", "aidlc.kit.toml"):
            self.assertIn('".gitattributes"', self.text(name), name)
        for wf in ("ci.yml", "kit.yml"):
            self.assertIn(r"\.gitattributes$", self.text(f".github/workflows/{wf}"), wf)

    def test_regression_step_strips_frontmatter_whitespace(self):
        # G-OPS-7: `type: fix ` must read as `fix`, as council.py reads it.
        for wf in ("ci.yml", "kit.yml"):
            self.assertIn("sed 's/[[:space:]]*$//'", self.text(f".github/workflows/{wf}"), wf)

    def test_regression_command_disables_patsub_replacement(self):
        # bash 5.2 expands `&` in ${var//pat/repl}; the test path must stay literal.
        for wf in ("ci.yml", "kit.yml"):
            text = self.text(f".github/workflows/{wf}")
            self.assertLess(text.index("shopt -u patsub_replacement"),
                            text.index('cmd="${template//'), wf)

    def test_gitattributes_keeps_scripts_lf(self):
        # G-OPS-5.
        text = self.text(".gitattributes")
        self.assertRegex(text, r"(?m)^\*\.sh\s+text\s+eol=lf\s*$")
        self.assertRegex(text, r"(?m)^\*\.yml\s+text\s+eol=lf\s*$")


@unittest.skipUnless(IS_KIT, "kit-only: counts the Node steps of the template ci.yml")
class TemplateCiNodeStepsTest(unittest.TestCase):
    def test_node_hashfiles_count_stays_six(self):
        text = read("ci.yml")
        self.assertEqual(text.count("if: ${{ hashFiles('package.json') != '' }}"), 6)


if __name__ == "__main__":
    unittest.main()
