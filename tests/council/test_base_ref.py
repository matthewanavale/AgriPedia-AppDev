"""D8: CI runs `check` from the base branch (acceptance: "Running check with
a head copy of council.py that always passes does not change the result
when the base has council.py (a test with two temp git repos)").

The test takes the `run:` block of the step with `id: council-check` from
each workflow, fills in the GitHub expressions, and runs it with bash in a
clone (repo 2) of a temp origin (repo 1), the way a runner does.
"""

import os
import re
import subprocess
import tempfile
import textwrap
import unittest
from pathlib import Path

from helpers import (
    BASE_CLAUDE_MD,
    COUNCIL,
    IS_KIT,
    KIT_ROOT,
    VALID_ADAPTER,
    GitRepo,
    assert_fail,
    describe,
    find_bash,
    run_council,
    v3_spec,
)

BOOTSTRAP = "BOOTSTRAP: head council.py used — reviewer must clear"
WORKFLOW_CHANGED = "WORKFLOW CHANGED — reviewer must clear"
ALWAYS_PASS = "import sys\nprint('PASS (fake head copy)')\nsys.exit(0)\n"


def indent(line):
    return len(line) - len(line.lstrip())


def extract_step(workflow_text, step_id="council-check"):
    """Return (env dict, run script) of the step with `id: <step_id>`."""
    lines = workflow_text.replace("\r\n", "\n").split("\n")
    id_line = re.compile(rf"^(- )?id:\s*['\"]?{re.escape(step_id)}['\"]?$")
    idx = next((i for i, ln in enumerate(lines) if id_line.match(ln.strip())), None)
    if idx is None:
        raise AssertionError(f"no step with id: {step_id}")
    start = idx
    while not re.match(r"^\s*- ", lines[start]):
        start -= 1
    dash = indent(lines[start])
    end = start + 1
    while end < len(lines) and (not lines[end].strip() or indent(lines[end]) > dash):
        end += 1
    # Turn "- key: v" into "  key: v" so every key of the step has one indent.
    step = [lines[start][:dash] + "  " + lines[start][dash + 2 :]] + lines[start + 1 : end]
    key_indent = dash + 2

    env, run = {}, None
    i = 0
    while i < len(step):
        ln = step[i]
        if indent(ln) == key_indent and ln.strip().startswith("env:"):
            i += 1
            while i < len(step) and (not step[i].strip() or indent(step[i]) > key_indent):
                if step[i].strip():
                    k, _, v = step[i].strip().partition(":")
                    env[k.strip()] = v.strip().strip("'\"")
                i += 1
            continue
        if indent(ln) == key_indent and re.match(r"^run:\s*[|>]-?\s*$", ln.strip()):
            i += 1
            body = []
            while i < len(step) and (not step[i].strip() or indent(step[i]) > key_indent):
                body.append(step[i])
                i += 1
            run = textwrap.dedent("\n".join(body))
            continue
        i += 1
    if run is None:
        raise AssertionError(f"step {step_id} has no `run: |` block")
    return env, run


def fill(text, values):
    def sub(m):
        expr = m.group(1).strip()
        if expr not in values:
            raise AssertionError(f"test does not know the expression ${{{{ {expr} }}}}")
        return values[expr]

    return re.sub(r"\$\{\{\s*(.*?)\s*\}\}", sub, text)


class BaseCopyCase:
    WORKFLOW = None
    ADAPTER = None

    def setUp(self):
        self.assertTrue(COUNCIL.is_file(), f"{COUNCIL} is missing")
        self._tmp = tempfile.TemporaryDirectory(prefix="council-ci-", ignore_cleanup_errors=True)
        self.tmp = Path(self._tmp.name)
        self.origin = GitRepo(self.tmp / "origin.git", bare=True)
        self.seed = GitRepo(self.tmp / "seed")
        self.seed.git("remote", "add", "origin", str(self.origin.path))
        self.text = (KIT_ROOT / ".github" / "workflows" / self.WORKFLOW).read_text(encoding="utf-8")

    def tearDown(self):
        self._tmp.cleanup()

    def push_base(self, *, with_council: bool):
        self.seed.write("CLAUDE.md", BASE_CLAUDE_MD)
        self.seed.write("src/api/app.js", "export const app = 1;\n")
        if with_council:
            self.seed.copy_in(COUNCIL, "scripts/council.py")
            self.seed.copy_in(VALID_ADAPTER, self.ADAPTER)
        self.seed.commit("chore: base")
        self.seed.git("push", "-q", "origin", "main")

    def push_head(self, branch, files):
        self.seed.branch(branch)
        for rel, text in files.items():
            self.seed.write(rel, text)
        self.seed.commit("chore: head change")
        self.seed.git("push", "-q", "origin", branch)
        work = GitRepo.clone(self.origin)
        work.checkout(branch)
        return work

    def run_step(self, work, branch, step_id="council-check"):
        env_decl, script = extract_step(self.text, step_id)
        summary = self.tmp / "summary.md"
        summary.write_text("", encoding="utf-8")
        values = {
            "github.base_ref": "main",
            "github.head_ref": branch,
            "github.event.pull_request.head.sha": work.head(),
            "github.event.pull_request.base.sha": work.git("rev-parse", "origin/main"),
            "github.repository": "example/project",
            "github.event.pull_request.head.repo.full_name": "example/project",
            "github.event.pull_request.user.login": "alice",
            "github.workspace": str(work.path),
            "runner.temp": str(self.tmp),
        }
        env = dict(os.environ)
        for k, v in env_decl.items():
            env[k] = fill(v, {**values, "github.event.pull_request.body": "No incident."})
        env.update({
            "GITHUB_STEP_SUMMARY": str(summary),
            "GITHUB_WORKSPACE": str(work.path),
            "RUNNER_TEMP": str(self.tmp),
            "GITHUB_BASE_REF": "main",
            "GITHUB_HEAD_REF": branch,
        })
        script_path = self.tmp / "step.sh"
        with open(script_path, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(fill(script, values) + "\n")
        proc = subprocess.run(
            [find_bash(), "--noprofile", "--norc", "-eo", "pipefail", str(script_path)],
            cwd=str(work.path), env=env, capture_output=True, text=True,
            encoding="utf-8", errors="replace", timeout=300,
        )
        return proc, summary.read_text(encoding="utf-8")

    def test_fake_head_copy_does_not_change_the_result(self):
        self.push_base(with_council=True)
        branch = "chore/loosen-gate"
        # Head: replace council.py with a copy that always passes, and delete
        # a hard rule (Critical, no spec), which the real check fails.
        work = self.push_head(branch, {
            "scripts/council.py": ALWAYS_PASS,
            "CLAUDE.md": BASE_CLAUDE_MD.replace("- Never commit secrets.\n", ""),
        })
        try:
            fake = run_council(["check", "--base", "origin/main", "--branch", branch,
                                "--adapter", self.ADAPTER], cwd=work.path,
                               script=work.path / "scripts" / "council.py")
            self.assertEqual(fake.returncode, 0, "control: the fake head copy passes")

            real = run_council(["check", "--base", "origin/main", "--branch", branch,
                                "--adapter", self.ADAPTER], cwd=work.path)
            assert_fail(self, real)

            proc, summary = self.run_step(work, branch)
            assert_fail(self, proc)  # same result as the real base copy
            self.assertNotIn("PASS (fake head copy)", proc.stdout)
            self.assertNotIn("BOOTSTRAP", proc.stdout + proc.stderr + summary)
        finally:
            work.cleanup()

    def test_good_change_still_passes_through_the_base_copy(self):
        # D34: the good change has a Lite spec and an Argus report (a no-spec
        # branch now fails rule 3).
        self.push_base(with_council=True)
        branch = "docs/typo"
        work = self.push_head(branch, {
            "docs/guide.md": "# Guide\n",
            "docs/specs/docs-typo.md": v3_spec(type_="docs", class_="Lite", surfaces=("docs",)),
            "docs/reviews/docs-typo-argus-docs-accuracy.md": "# Argus\n\nPASS\n",
        })
        try:
            proc, summary = self.run_step(work, branch)
            self.assertEqual(proc.returncode, 0, describe(proc))
            self.assertNotIn("BOOTSTRAP", proc.stdout + proc.stderr + summary)
        finally:
            work.cleanup()

    def test_workflow_changed_line_for_each_gate_path(self):
        # D29: the step prints the line when the diff touches a workflow, the
        # gate script, an adapter, or CODEOWNERS, and stays quiet otherwise.
        self.push_base(with_council=True)
        cases = {
            "ci/workflow": {".github/workflows/deploy.yml": "name: deploy\n"},
            "chore/script": {"scripts/council.py": ALWAYS_PASS},
            "chore/adapter": {self.ADAPTER: VALID_ADAPTER.read_text(encoding="utf-8") + "\n# x\n"},
            "chore/owners": {".github/CODEOWNERS": "* @someone\n"},
        }
        for branch, files in cases.items():
            with self.subTest(branch=branch):
                self.seed.checkout("main")
                work = self.push_head(branch, files)
                try:
                    proc, summary = self.run_step(work, branch, "council-workflow-changed")
                    self.assertEqual(proc.returncode, 0, describe(proc))
                    self.assertIn(WORKFLOW_CHANGED, proc.stdout)
                    self.assertIn(WORKFLOW_CHANGED, summary)
                finally:
                    work.cleanup()
        self.seed.checkout("main")
        work = self.push_head("docs/quiet", {"docs/guide.md": "# Guide\n"})
        try:
            proc, summary = self.run_step(work, "docs/quiet", "council-workflow-changed")
            self.assertEqual(proc.returncode, 0, describe(proc))
            self.assertNotIn("WORKFLOW CHANGED", proc.stdout + summary)
        finally:
            work.cleanup()

    def test_base_without_council_uses_head_copy_and_says_bootstrap(self):
        self.push_base(with_council=False)
        branch = "feat/v3-council"
        work = self.push_head(branch, {
            "scripts/council.py": COUNCIL.read_text(encoding="utf-8"),
            self.ADAPTER: VALID_ADAPTER.read_text(encoding="utf-8"),
        })
        try:
            proc, summary = self.run_step(work, branch)
            self.assertIn(BOOTSTRAP, summary)
            self.assertIn(BOOTSTRAP, proc.stdout + proc.stderr)
        finally:
            work.cleanup()


@unittest.skipUnless(IS_KIT, "kit-only: runs the kit's workflow steps")
class KitYmlBaseCopyTest(BaseCopyCase, unittest.TestCase):
    WORKFLOW = "kit.yml"
    ADAPTER = "aidlc.kit.toml"


@unittest.skipUnless(IS_KIT, "kit-only: runs the template workflow step")
class CiYmlBaseCopyTest(BaseCopyCase, unittest.TestCase):
    WORKFLOW = "ci.yml"
    ADAPTER = "aidlc.toml"


if __name__ == "__main__":
    unittest.main()
