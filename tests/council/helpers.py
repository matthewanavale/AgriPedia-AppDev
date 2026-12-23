"""Shared helpers for tests/council (standard library only).

CLI contract that these tests pin (the spec leaves flag names open; the
names below are the contract that `scripts/council.py` must implement):

    council.py hash <spec>
    council.py classify --diff <base> [--spec <file>] --adapter <file> --json
    council.py classify --plan <file-list> [--spec <file>] --adapter <file> --json
    council.py check --base <ref> --branch <name> --adapter <file> [--pr-body <file>]
    council.py validate-adapter <file>
    council.py links <files...>

`classify` and `check` read git in the current working directory, with
HEAD as the head commit. Exit codes: 0 pass, 1 fail, 2 usage or input error.
"""

from __future__ import annotations

import hashlib
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

KIT_ROOT = Path(__file__).resolve().parents[2]
COUNCIL = KIT_ROOT / "scripts" / "council.py"
FIXTURES = Path(__file__).resolve().parent / "fixtures"
VALID_ADAPTER = FIXTURES / "adapter-valid.toml"

# Tests that read the kit's own files (this spec, kit.yml, scope files) run
# only in the kit. A project that copies tests/council/ through the
# migration guide does not have the kit's own spec.
IS_KIT = (KIT_ROOT / "docs" / "specs" / "feat-v3-council.md").is_file()


def run_council(args, cwd=None, script=None):
    """Run council.py with the current interpreter. Never uses a shell."""
    script = Path(script) if script else COUNCIL
    # Python exits 2 when the script file is missing. Fail first, so an
    # "exit 2 = input error" assertion can never pass without council.py.
    if not script.is_file():
        raise AssertionError(f"{script} is missing")
    return subprocess.run(
        [sys.executable, str(script), *[str(a) for a in args]],
        cwd=str(cwd) if cwd else None,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        timeout=120,
    )


def describe(proc) -> str:
    return f"exit={proc.returncode}\nstdout:\n{proc.stdout}\nstderr:\n{proc.stderr}"


ARGPARSE_MARKERS = (
    "unrecognized arguments",
    "invalid choice",
    "the following arguments are required",
    "expected one argument",
)


def assert_fail(tc, proc):
    """Exit 1 from a failed rule, not from an unhandled exception (also 1)."""
    tc.assertEqual(proc.returncode, 1, describe(proc))
    tc.assertNotIn("Traceback (most recent call last)", proc.stderr, describe(proc))


def assert_input_error(tc, proc):
    """Exit 2 from an input error, not from argparse rejecting the call."""
    tc.assertEqual(proc.returncode, 2, describe(proc))
    out = proc.stdout + proc.stderr
    for marker in ARGPARSE_MARKERS:
        tc.assertNotIn(marker, out, "exit 2 came from argparse, not from the input check\n" + describe(proc))


# --------------------------------------------------------------------------
# Reference what-hash: an independent oracle for the spec "Hash" section.
# --------------------------------------------------------------------------

BOUNDARIES = {"## Implementation plan", "## Council status", "## Ship status"}


def ref_what_hash(text: str) -> str:
    # The spec: CRLF -> LF only. A lone CR is text (G-COR-6).
    lines = text.replace("\r\n", "\n").split("\n")
    if not lines or lines[0].rstrip() != "---":
        return "v2"
    end = next(i for i in range(1, len(lines)) if lines[i].rstrip() == "---")
    keys = [ln.split(":", 1)[0].strip() for ln in lines[1:end] if ":" in ln]
    if "what-hash" not in keys:
        return "v2"
    body, in_fence = [], False
    for line in lines[end + 1 :]:
        line = line.rstrip()
        if line.startswith("```"):
            in_fence = not in_fence
        elif not in_fence and line in BOUNDARIES:
            break
        body.append(line)
    while body and body[-1] == "":
        body.pop()
    data = ("\n".join(body) + "\n").encode("utf-8")
    return "sha256:" + hashlib.sha256(data).hexdigest()


def read_frontmatter_value(text: str, key: str):
    lines = text.replace("\r\n", "\n").split("\n")
    assert lines[0].strip() == "---", "no frontmatter"
    for line in lines[1:]:
        if line.strip() == "---":
            break
        k, _, v = line.partition(":")
        if k.strip() == key:
            return v.strip()
    return None


# --------------------------------------------------------------------------
# Spec text builders
# --------------------------------------------------------------------------


def v3_spec(
    *,
    type_="feat",
    class_="Normal",
    surfaces=("api", "docs"),
    breaking=False,
    what_hash="",
    approved_by="",
    approved_commit="",
    extra_frontmatter="",
    what_text="Add a widget endpoint.",
    plan_text="1. Write the route.",
):
    fm = (
        "---\n"
        f"type: {type_}\n"
        f"class: {class_}\n"
        f"surfaces: [{', '.join(surfaces)}]\n"
        f"breaking: {'true' if breaking else 'false'}\n"
        f"what-hash: {what_hash}\n"
        f"approved-by: {approved_by}\n"
        f"approved-commit: {approved_commit}\n"
        "atlas-rounds: 1\n"
        f"{extra_frontmatter}"
        "---\n"
    )
    body = (
        "\n# Spec: fixture\n\n"
        "## What & why\n\n"
        f"{what_text}\n\n"
        "## Acceptance criteria\n\n- [ ] It works.\n\n"
        "## Implementation plan\n\n"
        f"{plan_text}\n\n"
        "## Council status\n- [x] 1 branch\n"
    )
    return (fm + body).replace(": \n", ":\n")


def v2_spec(what_text="Fix a typo in the guide."):
    return (
        "# Spec: v2 fixture\n\n"
        "- **Type:** feature\n\n"
        "## What & why\n"
        f"{what_text}\n\n"
        "## Ship status\n- [x] 1 branch\n"
    )


# --------------------------------------------------------------------------
# Temporary git repositories
# --------------------------------------------------------------------------


def find_bash() -> str:
    """Git Bash on Windows (never the WSL launcher), plain bash elsewhere."""
    override = os.environ.get("COUNCIL_BASH")
    if override:
        return override
    found = shutil.which("bash")
    if os.name == "nt" and (not found or "system32" in found.lower() or "windowsapps" in found.lower()):
        exec_path = subprocess.run(
            ["git", "--exec-path"], capture_output=True, text=True
        ).stdout.strip()
        for parent in Path(exec_path).parents:
            for cand in (parent / "bin" / "bash.exe", parent / "usr" / "bin" / "bash.exe"):
                if cand.is_file():
                    return str(cand)
    if not found:
        raise RuntimeError("bash not found")
    return found


class GitRepo:
    """A throwaway git repository. Each test creates and deletes its own."""

    def __init__(self, path: Path | None = None, *, bare=False):
        self._tmp = None
        if path is None:
            self._tmp = tempfile.TemporaryDirectory(
                prefix="council-test-", ignore_cleanup_errors=True
            )
            path = Path(self._tmp.name)
        self.path = Path(path)
        self.path.mkdir(parents=True, exist_ok=True)
        args = ["init", "-q", "-b", "main"]
        if bare:
            args.append("--bare")
        self.git(*args)
        if not bare:
            self._configure()

    def _configure(self):
        self.git("config", "user.name", "Council Test")
        self.git("config", "user.email", "council-test@example.invalid")
        self.git("config", "core.autocrlf", "false")
        self.git("config", "commit.gpgsign", "false")

    @classmethod
    def clone(cls, source: "GitRepo") -> "GitRepo":
        repo = cls.__new__(cls)
        repo._tmp = tempfile.TemporaryDirectory(
            prefix="council-clone-", ignore_cleanup_errors=True
        )
        repo.path = Path(repo._tmp.name) / "work"
        subprocess.run(
            ["git", "clone", "-q", "-c", "core.autocrlf=false", str(source.path), str(repo.path)],
            check=True,
            capture_output=True,
        )
        repo._configure()
        return repo

    def cleanup(self):
        if self._tmp is not None:
            self._tmp.cleanup()

    def git(self, *args, check=True) -> str:
        proc = subprocess.run(
            ["git", *args],
            cwd=str(self.path),
            capture_output=True,
            text=True,
            encoding="utf-8",
        )
        if check and proc.returncode != 0:
            raise RuntimeError(f"git {' '.join(args)} failed:\n{proc.stderr}")
        return proc.stdout.strip()

    def write(self, rel: str, text: str):
        p = self.path / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        with open(p, "w", encoding="utf-8", newline="") as fh:
            fh.write(text)

    def read(self, rel: str) -> str:
        with open(self.path / rel, encoding="utf-8", newline="") as fh:
            return fh.read()

    def copy_in(self, src: Path, rel: str):
        p = self.path / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(src, p)

    def remove(self, rel: str):
        self.git("rm", "-q", rel)

    def commit(self, message: str) -> str:
        self.git("add", "-A")
        self.git("commit", "-q", "--allow-empty", "-m", message)
        return self.head()

    def head(self) -> str:
        return self.git("rev-parse", "HEAD")

    def branch(self, name: str):
        self.git("checkout", "-q", "-b", name)

    def checkout(self, name: str):
        self.git("checkout", "-q", name)

    def council(self, *args, script=None):
        return run_council(args, cwd=self.path, script=script)


BASE_CLAUDE_MD = (
    "# Project rules\n\n"
    "## Hard rules\n"
    "- Never push to main.\n"
    "- Never commit secrets.\n\n"
    "## Notes\n"
    "- Note one.\n"
    "- Note two.\n"
)


def project_repo(adapter_name="aidlc.toml") -> GitRepo:
    """A repo on `main` with the fixture adapter and a few project files."""
    repo = GitRepo()
    repo.copy_in(VALID_ADAPTER, adapter_name)
    repo.write("CLAUDE.md", BASE_CLAUDE_MD)
    repo.write("src/api/app.js", "export const app = 1;\n")
    repo.write("src/ui/app.css", "body { margin: 0; }\n")
    repo.write("docs/guide.md", "# Guide\n\nLine one.\n")
    repo.write("tests/app.test.js", "test('a', () => {});\ntest('b', () => {});\n")
    repo.write("package.json", '{"name": "fixture"}\n')
    repo.commit("chore: initial project")
    return repo


def lines(n: int, prefix="line") -> str:
    return "".join(f"{prefix} {i}\n" for i in range(n))


def add_approved_spec(repo: GitRepo, rel: str, *, what_text="Add a widget endpoint.", **kw) -> str:
    """Commit a v3 spec, then commit the approval fields the way /convene does.

    `approved-commit` is the head just before the approval commit, and
    `what-hash` is the reference hash of the approved WHAT text.
    Returns the approved commit.
    """
    repo.write(rel, v3_spec(what_text=what_text, **kw))
    approved = repo.commit(f"docs(spec): add {Path(rel).stem}")
    text = v3_spec(
        what_text=what_text,
        approved_by="alice",
        approved_commit=approved,
        **kw,
    )
    text = text.replace("what-hash:\n", f"what-hash: {ref_what_hash(text)}\n", 1)
    repo.write(rel, text)
    repo.commit(f"docs(spec): approve {Path(rel).stem}")
    return approved


def add_reports(repo: GitRepo, spec_name: str, *, atlas=True, argus=True):
    if atlas:
        repo.write(f"docs/reviews/{spec_name}-atlas-r1.md", "# Atlas (spec gate)\n\nREADY\n")
    if argus:
        repo.write(f"docs/reviews/{spec_name}-argus-security.md", "# Argus (code gate)\n\nPASS\n")
    repo.commit(f"docs(reviews): reports for {spec_name}")
