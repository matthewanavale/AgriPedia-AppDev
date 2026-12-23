"""The pointer-bump exception to rule 3, and the rule 2 path removal.

Spec: docs/specs/feat-council-pointer-bump.md, D3 (a)-(e), D3a, D7, D8,
D12, D14.

Each test builds a throwaway project repository: `main` holds the adapter,
`.gitmodules`, a gitlink at `modules/sub`, and a pin file. A gitlink needs
no submodule objects, and the check makes no network call (D3), so the
submodule SHAs are constants and the `.gitmodules` URL does not resolve.

A failed condition is named in the output by its D3 letter, for example
`(e)`, next to the words `pointer bump`.
"""

import json
import os
import re
import tempfile
import unittest
from pathlib import Path

from helpers import (
    COUNCIL,
    VALID_ADAPTER,
    add_approved_spec,
    add_reports,
    assert_fail,
    describe,
    project_repo,
)

SUB_PATH = "modules/sub"
PIN = "db/migrations/pin.test.js"  # on the fixture's critical `data` surface
BRANCH = "feat/bump-sub"
D7 = f"PASS rule 3: no spec; pointer bump of {SUB_PATH} with pin lines only"

# Submodule commits. The project repository never holds their objects.
SHA_OLD = "1" * 40
SHA_NEW = "2" * 40
SUB_URL = "https://example.invalid/no-such-org/sub.git"

PIN_BASE = (
    "// Pinned migration values.\n"
    "export const COUNT = 1;\n"
    "const LAST =\n"
    '  "001_init.sql";\n'
)
PIN_BUMPED = PIN_BASE.replace("COUNT = 1;", "COUNT = 3;").replace("001_init", "003_add_col")

POINTER_TABLE = (
    "[pointer_bumps]\n"
    f'submodules = ["{SUB_PATH}"]\n'
    f'pin_files = ["{PIN}"]\n'
    "pin_line_patterns = ['export const COUNT = \\d+;', '  \"\\d{3}_[a-z_]+\\.sql\";']\n"
)

TABLE_HEADER = re.compile(r"^\[[A-Za-z0-9_.-]+\]\s*$")


def without_pointer_table(text: str) -> str:
    """The adapter text with any `[pointer_bumps]` table removed."""
    out, skipping = [], False
    for line in text.splitlines(keepends=True):
        if line.strip() == "[pointer_bumps]":
            skipping = True
            continue
        if skipping and TABLE_HEADER.match(line):
            skipping = False
        if not skipping:
            out.append(line)
    return "".join(out)


BASE_ADAPTER = without_pointer_table(VALID_ADAPTER.read_text(encoding="utf-8"))
BUMP_ADAPTER = BASE_ADAPTER.rstrip("\n") + "\n\n" + POINTER_TABLE
EMPTY_ADAPTER = BASE_ADAPTER.rstrip("\n") + "\n\n" + (
    "[pointer_bumps]\nsubmodules = []\npin_files = []\npin_line_patterns = []\n"
)

GITMODULES = f'[submodule "sub"]\n\tpath = {SUB_PATH}\n\turl = {SUB_URL}\n'

# A path whose name holds a newline and a CI workflow command (D7).
EVIL_PATH = "src/x\n::error::injected.js"
EVIL_ESCAPED = "src/x\\n::error::injected.js"

# Runs council.py with subprocess.run wrapped, and logs every command it
# runs, one JSON list per line.
SPY_SCRIPT = '''\
import json, runpy, subprocess, sys
LOG = {log!r}
SCRIPT = {script!r}
_real_run = subprocess.run
def _spy(cmd, *args, **kwargs):
    with open(LOG, "a", encoding="utf-8") as fh:
        fh.write(json.dumps([str(c) for c in cmd]) + "\\n")
    return _real_run(cmd, *args, **kwargs)
subprocess.run = _spy
_RealPopen = subprocess.Popen
class _SpyPopen(_RealPopen):
    def __init__(self, cmd, *args, **kwargs):
        with open(LOG, "a", encoding="utf-8") as fh:
            fh.write(json.dumps([str(c) for c in (cmd if isinstance(cmd, (list, tuple)) else [cmd])]) + "\\n")
        super().__init__(cmd, *args, **kwargs)
subprocess.Popen = _SpyPopen
_real_check_output = subprocess.check_output
def _spy_co(cmd, *args, **kwargs):
    with open(LOG, "a", encoding="utf-8") as fh:
        fh.write(json.dumps([str(c) for c in (cmd if isinstance(cmd, (list, tuple)) else [cmd])]) + "\\n")
    return _real_check_output(cmd, *args, **kwargs)
subprocess.check_output = _spy_co
sys.argv[0] = SCRIPT
runpy.run_path(SCRIPT, run_name="__main__")
'''


class PointerBumpCase(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory(prefix="council-bump-", ignore_cleanup_errors=True)
        self.tmp = Path(self._tmp.name)
        self.repo = None

    def tearDown(self):
        if self.repo is not None:
            self.repo.cleanup()
        self._tmp.cleanup()

    # -- repository builders -------------------------------------------------

    def set_gitlink(self, sha: str, path: str = SUB_PATH):
        # An empty directory keeps `git add -A` from staging the gitlink's deletion.
        (self.repo.path / path).mkdir(parents=True, exist_ok=True)
        self.repo.git("update-index", "--add", "--cacheinfo", f"160000,{sha},{path}")

    def write_pin(self, pin):
        if isinstance(pin, bytes):
            (self.repo.path / PIN).parent.mkdir(parents=True, exist_ok=True)
            with open(self.repo.path / PIN, "wb") as fh:
                fh.write(pin)
        else:
            self.repo.write(PIN, pin)

    def make_base(self, *, adapter=BUMP_ADAPTER, base_sha=SHA_OLD, base_is_file=False,
                  pin_base=PIN_BASE):
        """`main`: adapter, .gitmodules, the gitlink (or a file), the pin file."""
        self.repo = project_repo()
        self.repo.write("aidlc.toml", adapter)
        self.repo.write(".gitmodules", GITMODULES)
        self.write_pin(pin_base)
        if base_is_file:
            self.repo.write(SUB_PATH, "not a submodule\n")
        else:
            self.set_gitlink(base_sha)
        self.repo.commit("chore: base with submodule")

    def bump(self, new_sha=None, *, pin=None, files=None, branch=BRANCH, head_is_file=False):
        self.repo.branch(branch)
        if head_is_file:
            self.repo.git("rm", "-q", "--cached", SUB_PATH)
            os.rmdir(self.repo.path / SUB_PATH)
            self.repo.write(SUB_PATH, "now a file\n")
        elif new_sha is not None:
            if (self.repo.path / SUB_PATH).is_file():
                self.repo.git("rm", "-q", "--cached", SUB_PATH)
                os.remove(self.repo.path / SUB_PATH)
            self.set_gitlink(new_sha)
        if pin is not None:
            self.write_pin(pin)
        for rel, text in (files or {}).items():
            self.repo.write(rel, text)
        self.repo.commit("chore: bump sub")

    def commit_index_with_evil_path(self, message: str):
        """Add EVIL_PATH to the index and commit the index as it is. Windows
        cannot hold the name in the working tree, so the commit is made
        with plumbing commands."""
        self.repo.git("config", "core.protectNTFS", "false")
        blob = self.repo.git("rev-parse", "HEAD:src/api/app.js")
        self.repo.git("update-index", "--add", "--cacheinfo", f"100644,{blob},{EVIL_PATH}")
        tree = self.repo.git("write-tree")
        sha = self.repo.git("commit-tree", tree, "-p", "HEAD", "-m", message)
        self.repo.git("update-ref", "HEAD", sha)

    def check(self, branch=BRANCH, *, author=None, pr_body=None, script=None):
        args = ["check", "--base", "main", "--branch", branch, "--adapter", "aidlc.toml"]
        if author is not None:
            args += ["--author", author]
        if pr_body is not None:
            body = self.tmp / "pr-body.md"
            body.write_text(pr_body, encoding="utf-8")
            args += ["--pr-body", body]
        return self.repo.council(*args, script=script)

    # -- assertions ----------------------------------------------------------

    def assertBumpPass(self, proc):
        self.assertEqual(proc.returncode, 0, describe(proc))
        self.assertIn(D7, proc.stdout, describe(proc))

    def assertBumpFail(self, proc, condition):
        assert_fail(self, proc)
        self.assertNotIn(D7, proc.stdout, describe(proc))
        self.assertIn("pointer bump", proc.stdout, describe(proc))
        self.assertIn(f"({condition})", proc.stdout, describe(proc))

    def assertPlainRule3Fail(self, proc):
        assert_fail(self, proc)
        self.assertNotIn(D7, proc.stdout, describe(proc))
        self.assertIn("FAIL rule 3", proc.stdout, describe(proc))

    def assertEscaped(self, proc, marker):
        """EVIL_PATH is printed escaped in the rule 3 line that holds
        `marker`, and no output line starts a workflow command."""
        for line in (proc.stdout + proc.stderr).splitlines():
            self.assertFalse(line.startswith("::"), describe(proc))
        rule3 = [line for line in proc.stdout.splitlines() if "rule 3" in line and marker in line]
        self.assertTrue(rule3, describe(proc))
        self.assertIn(EVIL_ESCAPED, rule3[0], describe(proc))


class ExceptionOffTest(PointerBumpCase):
    """Acceptance 1: no table, or empty `submodules`, fails rule 3 as today."""

    def test_no_table_fails_rule_3(self):
        self.make_base(adapter=BASE_ADAPTER)
        self.bump(SHA_NEW)
        self.assertPlainRule3Fail(self.check())

    def test_empty_submodules_fails_rule_3(self):
        self.make_base(adapter=EMPTY_ADAPTER)
        self.bump(SHA_NEW)
        self.assertPlainRule3Fail(self.check())


class Rule3PassTest(PointerBumpCase):
    def test_pointer_only_passes_with_d7_message(self):
        self.make_base()
        self.bump(SHA_NEW)
        self.assertBumpPass(self.check())

    def test_pointer_and_matching_pin_lines_pass(self):
        self.make_base()
        self.bump(SHA_NEW, pin=PIN_BUMPED)
        self.assertBumpPass(self.check())

    def test_unequal_added_and_deleted_counts_pass(self):
        # D3a: the counts of added and deleted lines need not be equal.
        self.make_base()
        pin = PIN_BASE.replace('  "001_init.sql";\n', '  "002_a.sql";\n  "003_b.sql";\n')
        self.bump(SHA_NEW, pin=pin)
        self.assertBumpPass(self.check())

    def test_trailing_cr_is_removed_before_the_match(self):
        # D3a: one trailing \r is removed from each content line.
        self.make_base()
        self.bump(SHA_NEW, pin=PIN_BASE.replace("COUNT = 1;\n", "COUNT = 3;\r\n"))
        self.assertBumpPass(self.check())

    def test_bot_author_pointer_bump_passes(self):
        # D14: the pointer-bump test runs before the bot exception.
        self.make_base()
        self.bump(SHA_NEW, pin=PIN_BUMPED)
        self.assertBumpPass(self.check(author="dependabot[bot]"))


class Rule3FailTest(PointerBumpCase):
    def test_other_path_fails_b(self):
        self.make_base()
        self.bump(SHA_NEW, files={"src/api/app.js": "export const app = 2;\n"})
        self.assertBumpFail(self.check(), "b")

    def test_gitmodules_edit_fails_b(self):
        self.make_base()
        self.bump(SHA_NEW, files={".gitmodules": GITMODULES.replace("no-such-org", "other-org")})
        self.assertBumpFail(self.check(), "b")

    def test_file_inside_the_submodule_directory_fails_b(self):
        self.make_base()
        self.repo.branch(BRANCH)
        self.repo.git("rm", "-q", "--cached", SUB_PATH)
        self.repo.write(f"{SUB_PATH}/vendored.js", "export const v = 1;\n")
        self.repo.commit("chore: vendor sub")
        self.assertBumpFail(self.check(), "b")

    def test_pin_file_only_fails_c(self):
        self.make_base()
        self.bump(None, pin=PIN_BUMPED)
        self.assertBumpFail(self.check(), "c")

    def test_normal_file_at_base_fails_d(self):
        self.make_base(base_is_file=True)
        self.bump(SHA_NEW)
        self.assertBumpFail(self.check(), "d")

    def test_normal_file_at_head_fails_d(self):
        self.make_base()
        self.bump(head_is_file=True)
        self.assertBumpFail(self.check(), "d")

    def test_non_matching_pin_line_fails_e(self):
        self.make_base()
        self.bump(SHA_NEW, pin=PIN_BUMPED + "it('skips the check', () => {});\n")
        self.assertBumpFail(self.check(), "e")

    def test_non_matching_deleted_pin_line_fails_e(self):
        self.make_base()
        self.bump(SHA_NEW, pin=PIN_BASE.replace("// Pinned migration values.\n", ""))
        self.assertBumpFail(self.check(), "e")

    def test_added_line_that_starts_with_plus_plus_is_tested_e(self):
        # D3a: an added line `++x` shows as `+++x`; it is a content line, not a header.
        self.make_base()
        self.bump(SHA_NEW, pin=PIN_BASE + "++x\n")
        self.assertBumpFail(self.check(), "e")

    def test_binary_pin_file_fails_e(self):
        # D3a, G-COR-1: the NUL is on an unchanged line, and the only changed
        # line matches a pattern. Only the `--numstat` binary test fails it.
        binary_base = PIN_BASE.replace("// Pinned migration values.", "// Pinned\0values.")
        self.make_base(pin_base=binary_base.encode("utf-8"))
        bumped = binary_base.replace("COUNT = 1;", "COUNT = 3;")
        self.bump(SHA_NEW, pin=bumped.encode("utf-8"))
        proc = self.check()
        self.assertBumpFail(proc, "e")
        self.assertIn("binary", proc.stdout, describe(proc))


class NoNetworkTest(PointerBumpCase):
    """D3: the check makes no network call and reads no submodule content.
    The `.gitmodules` URL does not resolve and the new pointer is a commit
    that exists nowhere; the bump still passes (D11 accepted risk), and no
    `git fetch` or `git ls-remote` runs."""

    def run_with_spy(self):
        log = self.tmp / "commands.jsonl"
        spy = self.tmp / "spy_council.py"
        spy.write_text(SPY_SCRIPT.format(log=str(log), script=str(COUNCIL)), encoding="utf-8")
        proc = self.check(script=spy)
        commands = []
        if log.is_file():
            commands = [json.loads(line) for line in log.read_text(encoding="utf-8").splitlines()]
        return proc, commands

    def test_pointer_bump_runs_no_fetch_or_ls_remote(self):
        self.make_base()
        self.bump(SHA_NEW, pin=PIN_BUMPED)
        proc, commands = self.run_with_spy()
        self.assertBumpPass(proc)
        git_calls = [c[1:] for c in commands if c and Path(c[0]).stem == "git"]
        # The spy saw the pointer-bump path run (the gitlink test uses ls-tree).
        self.assertTrue(any(c and c[0] == "ls-tree" for c in git_calls), git_calls)
        for call in git_calls:
            for word in ("fetch", "ls-remote", "clone", "submodule"):
                self.assertNotIn(word, call, call)

    def test_backward_bump_passes(self):
        # D11 accepted risk: the check does not prove that the bump moves forward.
        self.make_base(base_sha=SHA_NEW)
        self.bump(SHA_OLD)
        self.assertBumpPass(self.check())


class EscapedPathTest(PointerBumpCase):
    """D7: a path with a newline is printed escaped in rule 3 messages."""

    def test_pointer_bump_fail_message_escapes_the_path(self):
        self.make_base()
        self.bump(SHA_NEW)
        self.commit_index_with_evil_path("chore: add an evil path")
        proc = self.check()
        self.assertBumpFail(proc, "b")
        self.assertEscaped(proc, "not a pointer bump")

    def test_bot_fail_message_escapes_the_path(self):
        self.make_base(adapter=BASE_ADAPTER)
        self.repo.branch("dependabot/npm/lodash")
        self.commit_index_with_evil_path("chore(deps): bump lodash")
        proc = self.check("dependabot/npm/lodash", author="dependabot[bot]")
        assert_fail(self, proc)
        self.assertEscaped(proc, "lock files only")


class OtherRulesFirstTest(PointerBumpCase):
    def test_spec_on_the_branch_uses_the_normal_rules(self):
        # D8: a valid bump with a spec but no reports fails rule 5; no exception.
        self.make_base()
        self.repo.branch(BRANCH)
        add_approved_spec(self.repo, f"docs/specs/{BRANCH.replace('/', '-')}.md",
                          type_="feat", class_="Normal", surfaces=("data", "docs"))
        self.set_gitlink(SHA_NEW)
        self.repo.commit("chore: bump sub")
        proc = self.check()
        assert_fail(self, proc)
        self.assertNotIn(D7, proc.stdout, describe(proc))
        self.assertIn("rule 5", proc.stdout, describe(proc))

    def test_hotfix_bump_follows_rule_1(self):
        self.make_base()
        self.bump(SHA_NEW, branch="hotfix/bump-sub")
        proc = self.check("hotfix/bump-sub")
        assert_fail(self, proc)
        self.assertNotIn(D7, proc.stdout, describe(proc))
        self.assertIn("rule 1", proc.stdout, describe(proc))

    def test_bot_lockfile_only_still_passes_the_bot_exception(self):
        # D14: a bot pull request that is not a pointer bump falls through.
        self.make_base()
        self.repo.branch("dependabot/npm/lodash")
        self.repo.write("package-lock.json", '{"lockfileVersion": 3}\n')
        self.repo.commit("chore(deps): bump lodash")
        proc = self.check("dependabot/npm/lodash", author="dependabot[bot]")
        self.assertEqual(proc.returncode, 0, describe(proc))
        self.assertIn("bot author", proc.stdout, describe(proc))
        self.assertNotIn(D7, proc.stdout, describe(proc))


class Rule2RangeTest(PointerBumpCase):
    """D12. The pin file is on the critical `data` surface, so a range that
    keeps it in the path list is Critical."""

    BRANCH = "integration"

    def spec_work(self):
        add_approved_spec(self.repo, "docs/specs/feat-alpha.md", type_="feat", class_="Normal",
                          surfaces=("api",), what_text="Add alpha.")
        add_reports(self.repo, "feat-alpha", atlas=True, argus=True)
        self.repo.write("src/api/alpha.js", "export const alpha = 1;\n")
        self.repo.commit("feat: alpha")

    def test_bump_only_range_passes(self):
        self.make_base()
        self.bump(SHA_NEW, pin=PIN_BUMPED, branch=self.BRANCH)
        proc = self.check(self.BRANCH)
        self.assertEqual(proc.returncode, 0, describe(proc))
        self.assertIn("PASS rule 2", proc.stdout, describe(proc))

    def test_bump_plus_spec_work_passes(self):
        self.make_base()
        self.bump(SHA_NEW, pin=PIN_BUMPED, branch=self.BRANCH)
        self.spec_work()
        proc = self.check(self.BRANCH)
        self.assertEqual(proc.returncode, 0, describe(proc))
        self.assertIn("PASS rule 2", proc.stdout, describe(proc))

    def test_invalid_bump_plus_spec_work_is_classified_as_today(self):
        # A non-matching pin line: nothing is removed, the range stays Critical.
        self.make_base()
        self.bump(SHA_NEW, pin=PIN_BUMPED + "it('x', () => {});\n", branch=self.BRANCH)
        self.spec_work()
        proc = self.check(self.BRANCH)
        assert_fail(self, proc)
        self.assertIn("rule 6", proc.stdout, describe(proc))


if __name__ == "__main__":
    unittest.main()
