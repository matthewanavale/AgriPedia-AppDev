#!/usr/bin/env python3
"""Council gate script (v3). Python 3.11+, standard library only.

Subcommands:
    hash <spec>
        Print the what-hash (sha256:<hex>) of the spec's WHAT sections,
        or "v2" for a spec with no what-hash key.
    classify (--diff <base> | --plan <file-list>) [--spec <file>] [--adapter <file>] [--json]
        Print type_checks, surfaces, diff_class, lenses, and dropped.
    check --base <ref> --branch <name> [--adapter <file>] [--pr-body <file>]
          [--author <login>] [--head-repo <owner/name>] [--base-repo <owner/name>] [--json]
        The CI gate: pass rules 1-8 (see docs/COUNCIL.md). --author is the
        pull request author (bot exception). Rule 2 (integration branch)
        does not apply when --head-repo and --base-repo differ (a fork).
    validate-adapter <file>
        Schema check of an adapter (aidlc.toml), including the allow_v2 guard.
    links <files...>
        Exit 1 on any broken relative Markdown link.

`classify` and `check` read git in the current working directory, with
HEAD as the head commit. Git always runs with an argument list, never a
shell string.

Exit codes: 0 pass, 1 fail, 2 usage or input error.
"""

from __future__ import annotations

import argparse
import fnmatch
import hashlib
import json
import os
import re
import subprocess
import sys
import tomllib
from pathlib import Path
from urllib.parse import unquote

# --------------------------------------------------------------------------
# Constants
# --------------------------------------------------------------------------

CLASSES = ("Lite", "Normal", "Critical")
RANK = {c.lower(): i for i, c in enumerate(CLASSES)}

TYPES = ("feat", "fix", "refactor", "perf", "ci", "chore", "docs", "test", "revert")
TYPE_MIN = {
    "feat": "Normal",
    "fix": "Normal",
    "refactor": "Normal",
    "perf": "Normal",
    "ci": "Normal",
    "chore": "Lite",
    "docs": "Lite",
    "test": "Lite",
    "revert": "Lite",
}
PATH_TYPES = ("revert", "docs", "test", "ci")  # Q1-Q4
NOT_DECIDABLE = "not decidable from paths"

# Critical lenses are core, not adapter keys (D27). They are never dropped.
CRITICAL_LENSES = ("security", "data-safety", "ops-safety")
KNOWN_LENSES = (
    "security",
    "data-safety",
    "ops-safety",
    "correctness",
    "a11y",
    "ux",
    "ui",
    "docs-accuracy",
)

BOUNDARIES = {"## Implementation plan", "## Council status", "## Ship status"}
SPECS_DIR = "docs/specs"
REVIEWS_DIR = "docs/reviews"
HOTFIX_MAX_FILES = 3
HOTFIX_MAX_LINES = 50
DATA_SURFACE = "data"
# The surface that gives gate-file changes their lenses. In an integration
# range, it is class-raising like a critical surface.
GATE_SURFACE = "gate-files"
BOT_SUFFIX = "[bot]"


class InputError(Exception):
    """Bad input: exit code 2."""


# --------------------------------------------------------------------------
# Frontmatter subset parser
# --------------------------------------------------------------------------

KEY_RE = re.compile(r"^[A-Za-z0-9_][A-Za-z0-9_.-]*$")
INT_RE = re.compile(r"^-?[0-9]+$")
# A plain string must not start with a YAML indicator character.
BAD_START = set("[]{}\"'|>&*!%@`#,?")
BAD_ITEM_CHARS = set("[]{}\"'")


def _normalize(text: str) -> list[str]:
    # CRLF -> LF only. A lone CR is text, not a line break.
    return text.replace("\r\n", "\n").split("\n")


# Keys whose values are always strings. An all-digit commit hash such as
# 0123456 must keep its leading zero.
STRING_KEYS = {"what-hash", "approved-by", "approved-commit", "regression-test"}


def _parse_value(raw: str, key: str):
    value = raw.strip()
    if value == "":
        return ""
    if key in STRING_KEYS and INT_RE.match(value):
        return value
    if value in ("true", "false"):
        return value == "true"
    if INT_RE.match(value):
        return int(value)
    if value.startswith("["):
        if not value.endswith("]"):
            raise InputError(f"frontmatter key {key!r}: unclosed flow list")
        inner = value[1:-1].strip()
        if inner == "":
            return []
        items = []
        for item in inner.split(","):
            item = item.strip()
            if item == "" or any(ch in BAD_ITEM_CHARS for ch in item):
                raise InputError(
                    f"frontmatter key {key!r}: a list holds only plain strings"
                )
            items.append(item)
        return items
    if value[0] in BAD_START:
        raise InputError(
            f"frontmatter key {key!r}: value is outside the supported subset"
        )
    return value


def parse_frontmatter(text: str):
    """Return (frontmatter dict or None, index of the first body line).

    None means the text has no frontmatter (the first line is not `---`).
    """
    lines = _normalize(text)
    if not lines or lines[0].rstrip() != "---":
        return None, 0
    end = None
    for i in range(1, len(lines)):
        if lines[i].rstrip() == "---":
            end = i
            break
    if end is None:
        raise InputError("frontmatter has no closing `---` line")
    data: dict = {}
    for line in lines[1:end]:
        if line.strip() == "":
            continue
        if line[0].isspace():
            raise InputError(
                f"frontmatter line {line!r}: indented lines are outside the supported subset"
            )
        key, sep, raw = line.partition(":")
        key = key.strip()
        if not sep or not KEY_RE.match(key):
            raise InputError(f"frontmatter line {line!r}: expected `key: value`")
        if key in data:
            raise InputError(f"frontmatter key {key!r} appears twice")
        data[key] = _parse_value(raw, key)
    return data, end + 1


# --------------------------------------------------------------------------
# Hash
# --------------------------------------------------------------------------


def what_hash(text: str) -> str:
    """sha256 of the WHAT range, or "v2" when there is no what-hash key."""
    fm, body_start = parse_frontmatter(text)
    if fm is None or "what-hash" not in fm:
        return "v2"
    lines = _normalize(text)
    body: list[str] = []
    in_fence = False
    for line in lines[body_start:]:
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


def read_text_file(path: str) -> str:
    try:
        with open(path, encoding="utf-8", newline="") as fh:
            return fh.read()
    except FileNotFoundError:
        raise InputError(f"file not found: {path}") from None
    except (OSError, UnicodeDecodeError) as exc:
        raise InputError(f"cannot read {path}: {exc}") from None


# --------------------------------------------------------------------------
# Adapter
# --------------------------------------------------------------------------


def load_toml(path: str) -> dict:
    try:
        with open(path, "rb") as fh:
            return tomllib.load(fh)
    except FileNotFoundError:
        raise InputError(f"adapter not found: {path}") from None
    except tomllib.TOMLDecodeError as exc:
        raise InputError(f"adapter {path} is not valid TOML: {exc}") from None
    except OSError as exc:
        raise InputError(f"cannot read adapter {path}: {exc}") from None


def _is_str_list(value) -> bool:
    return isinstance(value, list) and all(isinstance(v, str) for v in value)


def _is_int(value) -> bool:
    return isinstance(value, int) and not isinstance(value, bool)


def adapter_errors(data: dict) -> list[str]:
    """Return a list of schema errors. An empty list means the adapter is valid."""
    errors: list[str] = []

    def table(name, parent=data, label=None):
        label = label or name
        value = parent.get(name)
        if not isinstance(value, dict):
            errors.append(f"[{label}] table is missing")
            return None
        return value

    def str_list(parent, key, label, *, non_empty=False):
        value = parent.get(key)
        if not _is_str_list(value):
            errors.append(f"{label}.{key} must be a list of strings")
        elif non_empty and not value:
            errors.append(f"{label}.{key} must not be empty")

    def string(parent, key, label):
        if not isinstance(parent.get(key), str) or not parent.get(key).strip():
            errors.append(f"{label}.{key} must be a non-empty string")

    project = table("project")
    if project is not None:
        string(project, "name", "project")
        str_list(project, "ask_first", "project")

    commands = table("commands")
    if commands is not None:
        for key in ("lint", "format_check", "test_all", "build", "regression"):
            string(commands, key, "commands")

    surfaces = table("surfaces")
    if surfaces is not None:
        if not surfaces:
            errors.append("[surfaces] must define at least one surface")
        for name, surface in surfaces.items():
            label = f"surfaces.{name}"
            if not isinstance(surface, dict):
                errors.append(f"[{label}] must be a table")
                continue
            str_list(surface, "globs", label, non_empty=True)
            str_list(surface, "lenses", label)
            for lens in surface.get("lenses") or []:
                if isinstance(lens, str) and lens not in KNOWN_LENSES:
                    errors.append(f"{label}.lenses: unknown lens {lens!r}")
            if not isinstance(surface.get("critical"), bool):
                errors.append(f"{label}.critical must be true or false")

    gate = table("gate_files")
    if gate is not None:
        str_list(gate, "globs", "gate_files", non_empty=True)
        str_list(gate, "rule_headings", "gate_files", non_empty=True)

    tests = table("tests")
    if tests is not None:
        str_list(tests, "globs", "tests", non_empty=True)
        str_list(tests, "exclude", "tests")

    types = table("types")
    if types is not None:
        for key in ("docs", "test", "ci"):
            str_list(types, key, "types")

    deps = table("deps")
    if deps is not None:
        str_list(deps, "manifests", "deps")
        str_list(deps, "lockfiles", "deps")

    if not _is_str_list(data.get("integration_branches")):
        errors.append("integration_branches must be a list of strings")

    # Bot exception: the PR author is trusted, the branch name is not.
    bots = data.get("bot_authors")
    if not _is_str_list(bots):
        errors.append("bot_authors must be a list of strings")
    else:
        for bot in bots:
            if not bot.endswith(BOT_SUFFIX) or bot == BOT_SUFFIX:
                errors.append(f"bot_authors: {bot!r} must be a bot login that ends in {BOT_SUFFIX!r}")
    if "bot_prefixes" in data:
        errors.append("bot_prefixes is not supported: a branch name is not trusted (use bot_authors)")

    models = table("models")
    if models is not None:
        for key in ("sage", "atlas", "crew", "argus_critical", "argus_advisory"):
            string(models, key, "models")

    cost = table("cost")
    if cost is not None:
        budget = cost.get("budget_tokens")
        if not isinstance(budget, dict):
            errors.append("cost.budget_tokens must be a table {lite, normal, critical}")
        else:
            for key in ("lite", "normal", "critical"):
                if not _is_int(budget.get(key)) or budget.get(key) <= 0:
                    errors.append(f"cost.budget_tokens.{key} must be a positive integer")
        string(cost, "round2", "cost")
        timeout = cost.get("agent_timeout_minutes")
        if not _is_int(timeout) or timeout <= 0:
            errors.append("cost.agent_timeout_minutes must be a positive integer")

    lenses = table("lenses")
    if lenses is not None:
        caps = lenses.get("caps")
        if not isinstance(caps, dict):
            errors.append("lenses.caps must be a table {lite, normal}")
        else:
            for key in ("lite", "normal"):
                if not _is_int(caps.get(key)) or caps.get(key) < 1:
                    errors.append(f"lenses.caps.{key} must be a positive integer")
        str_list(lenses, "priority", "lenses")
        for lens in lenses.get("priority") or []:
            if isinstance(lens, str) and lens not in KNOWN_LENSES:
                errors.append(f"lenses.priority: unknown lens {lens!r}")

    errors.extend(pointer_bump_errors(data))

    if data.get("ui_evidence") not in ("none", "manual", "playwright"):
        errors.append('ui_evidence must be "none", "manual", or "playwright"')

    allow_v2 = data.get("allow_v2")
    if not _is_str_list(allow_v2):
        errors.append("allow_v2 must be a list of strings")
    else:
        bad = [v for v in allow_v2 if v != "lite"]
        if bad:
            # D11: an adapter cannot remove Atlas or Argus from Normal or Critical.
            errors.append(
                f"allow_v2 may contain only \"lite\" (found {bad}); "
                "an adapter cannot remove Atlas or Argus from Normal or Critical"
            )
    return errors


POINTER_LIST_KEYS = ("submodules", "pin_files", "pin_line_patterns")


def pointer_bump_errors(data: dict) -> list[str]:
    """Schema errors of the optional [pointer_bumps] table (D2, D6)."""
    if "pointer_bumps" not in data:
        return []
    table = data["pointer_bumps"]
    if not isinstance(table, dict):
        return ["[pointer_bumps] must be a table"]
    errors: list[str] = []
    for key in sorted(k for k in table if k not in POINTER_LIST_KEYS):
        errors.append(f"pointer_bumps: unknown key {key!r} (known keys: {', '.join(POINTER_LIST_KEYS)})")
    for key in POINTER_LIST_KEYS:
        if key in table and not _is_str_list(table[key]):
            errors.append(f"pointer_bumps.{key} must be a list of strings")
    if errors:
        return errors
    submodules = table.get("submodules", [])
    pin_files = table.get("pin_files", [])
    patterns = table.get("pin_line_patterns", [])
    for pattern in patterns:
        try:
            re.compile(pattern)
        except re.error as exc:
            errors.append(f"pointer_bumps.pin_line_patterns: {pattern!r} does not compile: {exc}")
    if pin_files and not patterns:
        errors.append("pointer_bumps.pin_line_patterns must not be empty when pin_files is not empty")
    for path in sorted(set(submodules) & set(pin_files)):
        errors.append(f"pointer_bumps: {path!r} is in both submodules and pin_files")
    gate = data.get("gate_files")
    gate_globs = gate.get("globs") if isinstance(gate, dict) else None
    if _is_str_list(gate_globs):
        for key, paths in (("submodules", submodules), ("pin_files", pin_files)):
            for path in paths:
                if matches(path, gate_globs):
                    errors.append(f"pointer_bumps.{key}: {path!r} is a gate file ([gate_files] globs)")
    return errors


def pointer_bumps(adapter: dict) -> dict:
    """The [pointer_bumps] table with defaults. An absent table turns the exception off."""
    table = adapter.get("pointer_bumps") or {}
    return {
        "submodules": list(table.get("submodules", [])),
        "pin_files": list(table.get("pin_files", [])),
        "pin_line_patterns": list(table.get("pin_line_patterns", [])),
    }


def load_adapter(path: str) -> dict:
    data = load_toml(path)
    errors = adapter_errors(data)
    if errors:
        raise InputError(
            f"adapter {path} is not valid (run validate-adapter): " + "; ".join(errors)
        )
    return data


# --------------------------------------------------------------------------
# Git
# --------------------------------------------------------------------------


def git(*args: str, check: bool = True) -> subprocess.CompletedProcess:
    try:
        proc = subprocess.run(
            ["git", *args],
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
        )
    except FileNotFoundError:
        raise InputError("git is not installed") from None
    if check and proc.returncode != 0:
        raise InputError(f"git {' '.join(args)} failed: {proc.stderr.strip()}")
    return proc


def git_ok(*args: str) -> bool:
    return git(*args, check=False).returncode == 0


def merge_base(base: str) -> str:
    if not git_ok("rev-parse", "--verify", "--quiet", f"{base}^{{commit}}"):
        raise InputError(f"base ref {base!r} is not a commit")
    return git("merge-base", base, "HEAD").stdout.strip()


def changed_paths(mb: str) -> list[str]:
    out = git("diff", "--name-only", "-z", "--no-renames", mb, "HEAD").stdout
    return sorted({p for p in out.split("\0") if p})


def numstat(mb: str) -> dict[str, int | None]:
    """Changed lines per path. None means a binary change (git prints `-`)."""
    out = git("diff", "--numstat", "-z", "--no-renames", mb, "HEAD").stdout
    result: dict[str, int | None] = {}
    for record in out.split("\0"):
        if not record:
            continue
        parts = record.split("\t", 2)
        if len(parts) != 3:
            continue
        added, deleted, path = parts
        if not (added.isdigit() and deleted.isdigit()):
            result[path] = None
            continue
        result[path] = int(added) + int(deleted)
    return result


def deleted_line_numbers(mb: str, path: str) -> list[int]:
    """Line numbers (1-based, in the base file) that the diff deletes."""
    out = git("diff", "--text", "--unified=0", "--no-renames", "--no-color", "--no-ext-diff",
              mb, "HEAD", "--", path).stdout
    numbers: list[int] = []
    for line in out.split("\n"):
        m = re.match(r"^@@ -(\d+)(?:,(\d+))? \+\d+(?:,\d+)? @@", line)
        if not m:
            continue
        start = int(m.group(1))
        count = int(m.group(2)) if m.group(2) is not None else 1
        numbers.extend(range(start, start + count))
    return numbers


def show(rev: str, path: str) -> str | None:
    proc = git("show", f"{rev}:{path}", check=False)
    return proc.stdout if proc.returncode == 0 else None


def head_has(path: str) -> bool:
    return git_ok("cat-file", "-e", f"HEAD:{path}")


def head_files(prefix: str) -> list[str]:
    out = git("ls-tree", "-r", "--name-only", "-z", "HEAD", "--", prefix).stdout
    return [p for p in out.split("\0") if p]


# --------------------------------------------------------------------------
# Pointer bumps (spec feat-council-pointer-bump: D3, D3a, D7)
# --------------------------------------------------------------------------

GITLINK_MODE = "160000"
CONTROL_CHAR_RE = re.compile(r"[\x00-\x1f\x7f-\x9f]")


def escape_controls(text: str) -> str:
    """D7: `text` with each control character escaped (a newline prints as
    `\\n`), so a path name cannot start a CI workflow command."""
    return CONTROL_CHAR_RE.sub(lambda m: m.group().encode("unicode_escape").decode("ascii"), text)


def gitlink_sha(rev: str, path: str) -> str | None:
    """The commit SHA of the gitlink at `rev:path`, or None when `path` is
    not a gitlink (mode 160000) at `rev`."""
    out = git("ls-tree", "-z", rev, "--", path, check=False).stdout
    for record in out.split("\0"):
        meta, _, name = record.partition("\t")
        parts = meta.split()
        if name == path and len(parts) == 3 and parts[0] == GITLINK_MODE and parts[1] == "commit":
            return parts[2]
    return None


def pin_lines_ok(mb: str, path: str, patterns: list[str], binary: bool) -> tuple[bool, str]:
    """D3a: every added and deleted line of `path` fully matches a pattern."""
    if binary:
        return False, f"pin file {path} is a binary change"
    # Bytes, split on LF only: a lone CR inside a line must not start a new
    # line that the `+`/`-` test would skip.
    try:
        proc = subprocess.run(
            ["git", "diff", "--text", "--unified=0", "--no-renames", "--no-color",
             "--no-ext-diff", "--no-textconv", mb, "HEAD", "--", path],
            capture_output=True,
        )
    except FileNotFoundError:
        raise InputError("git is not installed") from None
    if proc.returncode != 0:
        return False, f"git diff of pin file {path} failed"
    compiled = [re.compile(p) for p in patterns]
    in_hunks = False
    for raw in proc.stdout.split(b"\n"):
        line = raw.decode("utf-8", errors="replace")
        if line.startswith("@@"):
            in_hunks = True
            continue
        if not in_hunks or not line or line[0] not in "+-":
            continue  # file header, `\ No newline at end of file`, or the end
        content = line[1:]
        if content.endswith("\r"):
            content = content[:-1]
        if not any(c.fullmatch(content) for c in compiled):
            return False, f"pin file {path}: line {content!r} matches no pin_line_patterns entry"
    return True, ""


def pointer_bump(mb: str, paths: list[str], adapter: dict, *,
                 all_paths: bool = True) -> tuple[bool, str, list[str]]:
    """The pointer-bump test (D3 (a)-(e)). Returns (ok, reason, S), where S
    is the changed paths that are in `submodules` or `pin_files`, and
    `reason` names the first condition that failed. It makes no network
    call and reads no submodule content.

    With all_paths=False (rule 2, D12), other paths are allowed: condition
    (b) is not tested."""
    cfg = pointer_bumps(adapter)
    submodules, pin_files = cfg["submodules"], cfg["pin_files"]
    if not submodules:
        return False, "(a) no submodules are declared in [pointer_bumps]", []
    declared = set(submodules) | set(pin_files)
    selected = [p for p in paths if p in declared]
    if all_paths:
        others = [p for p in paths if p not in declared]
        if others:
            return False, f"(b) a path is not a declared submodule or pin file: {others[0]}", selected
    subs = [p for p in selected if p in submodules]
    if not subs:
        return False, "(c) no declared submodule pointer changes", selected
    for path in subs:
        old, new = gitlink_sha(mb, path), gitlink_sha("HEAD", path)
        if old is None or new is None:
            side = "the merge base" if old is None else "HEAD"
            return False, f"(d) {path} is not a gitlink at {side}", selected
    pins = [p for p in selected if p in pin_files]
    if pins:
        counts = numstat(mb)
        for path in pins:
            ok, why = pin_lines_ok(mb, path, cfg["pin_line_patterns"], counts.get(path, 0) is None)
            if not ok:
                return False, f"(e) {why}", selected
    return True, "", selected


SPEC_ONLY_PREFIXES = (f"{SPECS_DIR}/", f"{REVIEWS_DIR}/")


def revert_subjects(base: str) -> list[str]:
    """Subjects of the range's own commits for Q1, without merge commits and
    without commits that change only docs/specs/** and docs/reviews/** (D33)."""
    out = git("rev-list", "--no-merges", f"{base}..HEAD").stdout
    subjects: list[str] = []
    for sha in (s.strip() for s in out.split("\n")):
        if not sha:
            continue
        files = git("diff-tree", "--no-commit-id", "--name-only", "-r", "-z", "--root", sha).stdout
        paths = [p for p in files.split("\0") if p]
        if paths and all(p.startswith(SPEC_ONLY_PREFIXES) for p in paths):
            continue
        subjects.append(git("log", "-1", "--format=%s", sha).stdout.strip())
    return subjects


# --------------------------------------------------------------------------
# Classify
# --------------------------------------------------------------------------


def matches(path: str, globs) -> bool:
    return any(fnmatch.fnmatchcase(path, g) for g in globs or [])


def max_class(*classes: str | None) -> str:
    present = [c for c in classes if c]
    return max(present, key=lambda c: RANK[c.lower()]) if present else "Lite"


def class_rank(value: str) -> int:
    return RANK[value.lower()]


def heading_paths(text: str) -> list[list[str]]:
    """For each line (index = line number - 1), the stack of headings above it."""
    stacks: list[list[str]] = []
    stack: list[tuple[int, str]] = []
    in_fence = False
    for line in _normalize(text):
        stripped = line.rstrip()
        if stripped.startswith("```"):
            in_fence = not in_fence
        elif not in_fence:
            m = re.match(r"^(#{1,6})\s+(.*?)\s*#*\s*$", stripped)
            if m:
                level = len(m.group(1))
                while stack and stack[-1][0] >= level:
                    stack.pop()
                stack.append((level, m.group(2).strip()))
        stacks.append([h for _, h in stack])
    return stacks


def is_rule_heading(heading: str, rule_headings) -> bool:
    h = heading.strip().lower()
    for rule in rule_headings or []:
        r = rule.strip().lower()
        if h == r or (h.startswith(r) and not h[len(r)].isalnum()):
            return True
    return False


def compute_rule_class(mb: str, paths: list[str], adapter: dict) -> tuple[str, list[str]]:
    """rule_class from deleted lines (D21). Returns (class, reasons)."""
    gate_globs = adapter["gate_files"]["globs"]
    rule_headings = adapter["gate_files"]["rule_headings"]
    test_globs = adapter["tests"]["globs"]
    result = "Lite"
    reasons: list[str] = []
    for path in paths:
        is_gate = matches(path, gate_globs)
        is_test = matches(path, test_globs)
        if not (is_gate or is_test):
            continue
        deleted = deleted_line_numbers(mb, path)
        if not deleted:
            continue
        if is_test and class_rank(result) < class_rank("Normal"):
            result = "Normal"
            reasons.append(f"lines deleted in test file {path}")
        if is_gate:
            if class_rank(result) < class_rank("Normal"):
                result = "Normal"
            reasons.append(f"lines deleted in gate file {path}")
            base_text = show(mb, path) or ""
            stacks = heading_paths(base_text)
            for n in deleted:
                if 0 < n <= len(stacks) and any(
                    is_rule_heading(h, rule_headings) for h in stacks[n - 1]
                ):
                    result = "Critical"
                    reasons.append(f"rule line deleted in {path} (line {n})")
                    break
    return result, reasons


def touched_surfaces(paths: list[str], adapter: dict) -> list[str]:
    return [
        name
        for name, surface in adapter["surfaces"].items()
        if any(matches(p, surface["globs"]) for p in paths)
    ]


def compute_surface_class(paths: list[str], adapter: dict) -> tuple[str, list[str]]:
    reasons: list[str] = []
    critical = False
    for name, surface in adapter["surfaces"].items():
        if surface["critical"]:
            hits = [p for p in paths if matches(p, surface["globs"])]
            if hits:
                critical = True
                reasons.append(f"critical surface {name}: {hits[0]}")
    ask = [p for p in paths if matches(p, adapter["project"]["ask_first"])]
    if ask:
        critical = True
        reasons.append(f"ask_first path: {ask[0]}")
    if critical:
        return "Critical", reasons
    gate = [p for p in paths if matches(p, adapter["gate_files"]["globs"])]
    if gate:
        return "Normal", [f"gate file: {gate[0]}"]
    return "Lite", reasons


def compute_type_min(spec_fm: dict | None, paths: list[str], adapter: dict) -> str | None:
    if spec_fm is None:
        return None  # D28: no spec, no type_min
    type_ = spec_fm.get("type")
    if type_ not in TYPE_MIN:
        raise InputError(f"spec type {type_!r} is not one of {', '.join(TYPES)}")
    result = TYPE_MIN[type_]
    if spec_fm.get("breaking") is True:
        result = max_class(result, "Normal")
    if type_ == "chore" and any(matches(p, adapter["deps"]["manifests"]) for p in paths):
        result = max_class(result, "Normal")
    return result


def type_checks(paths: list[str], adapter: dict, base: str | None) -> dict:
    gate_globs = adapter["gate_files"]["globs"]
    types = adapter["types"]
    result: dict = {}
    if base is None:
        result["revert"] = "not decidable without a git range"
    else:
        subjects = revert_subjects(base)
        result["revert"] = bool(subjects) and all(s.startswith('Revert "') for s in subjects)
    result["docs"] = bool(paths) and all(
        matches(p, types["docs"]) and not matches(p, gate_globs) for p in paths
    )
    result["test"] = bool(paths) and all(matches(p, types["test"]) for p in paths)
    result["ci"] = bool(paths) and all(matches(p, types["ci"]) for p in paths)
    for type_ in ("perf", "refactor", "fix", "feat", "chore"):
        result[type_] = NOT_DECIDABLE
    return result


def select_lenses(surfaces: list[str], diff_class: str, adapter: dict) -> tuple[list[str], list[str]]:
    relevant: list[str] = []
    for name in surfaces:
        for lens in adapter["surfaces"][name]["lenses"]:
            if lens not in relevant:
                relevant.append(lens)
    critical = [lens for lens in CRITICAL_LENSES if lens in relevant]
    priority = list(adapter["lenses"]["priority"])
    others = [lens for lens in relevant if lens not in critical]
    others.sort(key=lambda lens: (priority.index(lens) if lens in priority else len(priority), lens))
    if diff_class == "Critical":
        return critical + others, []
    cap = adapter["lenses"]["caps"][diff_class.lower()]
    room = max(0, cap - len(critical))
    return critical + others[:room], others[room:]


def classify_paths(paths: list[str], adapter: dict, spec_fm: dict | None,
                   base: str | None, mb: str | None) -> dict:
    type_min = compute_type_min(spec_fm, paths, adapter)
    surface_class, surface_reasons = compute_surface_class(paths, adapter)
    if mb is not None:
        rule_class, rule_reasons = compute_rule_class(mb, paths, adapter)
    else:
        rule_class, rule_reasons = "Lite", ["no git range: deleted lines not read"]
    diff_class = max_class(type_min, surface_class, rule_class)
    surfaces = touched_surfaces(paths, adapter)
    lenses, dropped = select_lenses(surfaces, diff_class, adapter)
    return {
        "type_checks": type_checks(paths, adapter, base),
        "surfaces": surfaces,
        "diff_class": diff_class,
        "lenses": lenses,
        "dropped": dropped,
        "type_min": type_min,
        "surface_class": surface_class,
        "rule_class": rule_class,
        "reasons": surface_reasons + rule_reasons,
        "paths": paths,
    }


def spec_frontmatter_from_file(path: str | None) -> dict | None:
    if path is None:
        return None
    fm, _ = parse_frontmatter(read_text_file(path))
    return fm


def cmd_classify(args) -> int:
    adapter = load_adapter(args.adapter)
    spec_fm = spec_frontmatter_from_file(args.spec)
    if args.diff is not None:
        mb = merge_base(args.diff)
        paths = changed_paths(mb)
        result = classify_paths(paths, adapter, spec_fm, args.diff, mb)
    else:
        text = read_text_file(args.plan)
        paths = sorted({ln.strip() for ln in _normalize(text) if ln.strip()})
        result = classify_paths(paths, adapter, spec_fm, None, None)
    if args.json:
        print(json.dumps(result, indent=2))
    else:
        print(f"diff_class: {result['diff_class']}")
        print(f"  type_min: {result['type_min']}, surface_class: {result['surface_class']}, "
              f"rule_class: {result['rule_class']}")
        for reason in result["reasons"]:
            print(f"  - {reason}")
        print(f"surfaces: {', '.join(result['surfaces']) or '(none)'}")
        print(f"lenses: {', '.join(result['lenses']) or '(none)'}")
        print(f"dropped (not reviewed): {', '.join(result['dropped']) or '(none)'}")
        print("type_checks:")
        for key, value in result["type_checks"].items():
            print(f"  {key}: {value}")
    return 0


# --------------------------------------------------------------------------
# Check
# --------------------------------------------------------------------------


def spec_name_for_branch(branch: str) -> str | None:
    """`<type>/<name>` -> `<type>-<name>`; `hotfix/<name>` -> `fix-<name>`."""
    if "/" not in branch:
        return None
    prefix, rest = branch.split("/", 1)
    if not prefix or not rest:
        return None
    if prefix == "hotfix":
        prefix = "fix"
    return f"{prefix}-{rest.replace('/', '-')}"


def reports_exist(spec_name: str, kind: str) -> bool:
    pattern = f"{REVIEWS_DIR}/{spec_name}-{kind}-*.md" if kind == "argus" else \
        f"{REVIEWS_DIR}/{spec_name}-atlas-r*.md"
    return any(fnmatch.fnmatchcase(p, pattern) for p in head_files(REVIEWS_DIR))


class Checker:
    def __init__(self, base: str, branch: str, adapter: dict, pr_body: str | None,
                 author: str | None = None, head_repo: str | None = None,
                 base_repo: str | None = None):
        self.base = base
        self.branch = branch
        self.adapter = adapter
        self.pr_body = pr_body
        self.author = (author or "").strip()
        self.head_repo = (head_repo or "").strip()
        self.base_repo = (base_repo or "").strip()
        self.mb = merge_base(base)
        self.paths = changed_paths(self.mb)
        self.messages: list[str] = []

    def say(self, text: str):
        self.messages.append(text)

    def classify(self, spec_fm: dict | None) -> dict:
        return classify_paths(self.paths, self.adapter, spec_fm, self.base, self.mb)

    def from_fork(self) -> bool:
        """True when the CI says the head repository is not the base repository.

        An empty head repo with a known base repo counts as a fork: GitHub
        sends head.repo = null for a deleted fork (fail closed)."""
        if not self.base_repo:
            return False
        if not self.head_repo:
            return True
        return self.head_repo.lower() != self.base_repo.lower()

    # Rule 1
    def hotfix_without_spec(self, name: str) -> bool:
        ok = True
        body_lines = _normalize(self.pr_body or "")
        if not any(ln.lstrip().startswith("Incident:") for ln in body_lines):
            self.say("FAIL rule 1: a hotfix without a spec needs a PR body line that starts with `Incident:`")
            ok = False
        test_globs = self.adapter["tests"]["globs"]
        counted = {
            p: n for p, n in numstat(self.mb).items()
            if not matches(p, test_globs) and not p.startswith(f"{REVIEWS_DIR}/")
        }
        binary = sorted(p for p, n in counted.items() if n is None)
        if binary:
            self.say(
                "FAIL rule 1: a hotfix without a spec must not change a binary file "
                f"(the size limit cannot count it): {', '.join(binary)}"
            )
            ok = False
        lines_changed = sum(n for n in counted.values() if n is not None)
        if len(counted) > HOTFIX_MAX_FILES or lines_changed > HOTFIX_MAX_LINES:
            self.say(
                f"FAIL rule 1: a hotfix without a spec may change at most {HOTFIX_MAX_FILES} files "
                f"and {HOTFIX_MAX_LINES} lines outside test files "
                f"(found {len(counted)} files, {lines_changed} lines)"
            )
            ok = False
        data = self.adapter["surfaces"].get(DATA_SURFACE)
        if data and any(matches(p, data["globs"]) for p in self.paths):
            self.say("FAIL rule 1: a hotfix without a spec must not touch the Data surface")
            ok = False
        # D34: Argus reports at every class.
        result = self.classify(None)
        reports = [p for p in head_files(REVIEWS_DIR)
                   if fnmatch.fnmatchcase(p, f"{REVIEWS_DIR}/hotfix-{name}-argus-*.md")]
        if not reports:
            self.say(
                f"FAIL rule 1: a hotfix without a spec needs Argus reports at every class; "
                f"{REVIEWS_DIR}/hotfix-{name}-argus-*.md is missing"
            )
            ok = False
        if ok:
            self.say(f"PASS rule 1: hotfix without a spec (diff_class {result['diff_class']})")
        return ok

    def read_v3_spec(self, spec_path: str) -> tuple[str, dict, str, list]:
        """Return (text, frontmatter, class, surfaces) of a v3 spec at HEAD."""
        text = show("HEAD", spec_path)
        if text is None:
            raise InputError(f"cannot read {spec_path} at HEAD")
        fm, _ = parse_frontmatter(text)
        spec_class = fm.get("class") if fm else None
        if not isinstance(spec_class, str) or spec_class.lower() not in RANK:
            raise InputError(f"{spec_path}: class must be one of {', '.join(CLASSES)}")
        spec_surfaces = fm.get("surfaces", [])
        if not isinstance(spec_surfaces, list):
            raise InputError(f"{spec_path}: surfaces must be a flow list")
        return text, fm, spec_class.capitalize(), spec_surfaces

    # Rule 5 for one spec. `cls` decides whether Atlas reports are needed.
    def check_reports(self, spec_path: str, cls: str, *, hotfix: bool) -> bool:
        spec_name = Path(spec_path).stem
        ok = True
        if cls != "Lite" and not hotfix and not reports_exist(spec_name, "atlas"):
            self.say(f"FAIL rule 5: {spec_path}: {REVIEWS_DIR}/{spec_name}-atlas-r*.md is missing")
            ok = False
        # D34: Argus reports are required for every class, including Lite.
        if not reports_exist(spec_name, "argus"):
            self.say(f"FAIL rule 5: {spec_path}: {REVIEWS_DIR}/{spec_name}-argus-*.md is missing")
            ok = False
        return ok

    # Rules 4-8 for the spec of a feature branch (the spec exists at HEAD).
    def check_spec(self, spec_path: str, *, hotfix: bool) -> bool:
        text = show("HEAD", spec_path)
        if text is None:
            raise InputError(f"cannot read {spec_path} at HEAD")
        fm, _ = parse_frontmatter(text)

        # Rule 4: v2 spec (D16).
        if fm is None or "what-hash" not in fm:
            result = self.classify(None)
            allowed = [c.lower() for c in self.adapter["allow_v2"]]
            if result["diff_class"] == "Lite" or result["diff_class"].lower() in allowed:
                self.say(f"PASS rule 4: v2 spec {spec_path}, diff_class {result['diff_class']}")
                return True
            self.say(
                f"FAIL rule 4: {spec_path} is a v2 spec, but diff_class is "
                f"{result['diff_class']}; Normal and Critical need a v3 spec (/convene)"
            )
            return False

        text, fm, spec_class, spec_surfaces = self.read_v3_spec(spec_path)
        result = self.classify(fm)
        diff_class = result["diff_class"]
        effective = max_class(diff_class, spec_class)
        prefix = f"{spec_path}:"

        # Rule 5: reports.
        ok = self.check_reports(spec_path, effective, hotfix=hotfix)

        # Rule 6: class.
        if class_rank(spec_class) < class_rank(diff_class):
            self.say(f"FAIL rule 6: {prefix} class {spec_class} is lower than diff_class {diff_class}")
            ok = False

        # Rule 7: surfaces.
        unlisted = [s for s in result["surfaces"] if s not in spec_surfaces]
        if unlisted:
            self.say(f"FAIL rule 7: {prefix} the diff touches surfaces not in the spec: {', '.join(unlisted)}")
            ok = False

        # Rule 8: the spec belongs to its branch at every class (D31, erratum E3),
        # so a new branch cannot reuse a merged spec and its old reports.
        if spec_path not in self.paths:
            self.say(
                f"FAIL rule 8: {spec_path} is not changed on this branch; a spec "
                "belongs to its branch, so add or update the spec here"
            )
            ok = False

        # Rule 8: approval (D12, D31).
        if effective != "Lite":
            ok = self.check_approval(spec_path, text, fm) and ok

        # Rule 8: type check.
        type_ = fm.get("type")
        if type_ in PATH_TYPES and result["type_checks"].get(type_) is not True:
            self.say(f"FAIL rule 8: {prefix} type {type_} does not match the changed paths")
            ok = False

        if ok:
            self.say(f"PASS rules 3-8: {spec_path} (class {spec_class}, diff_class {diff_class})")
        return ok

    def check_approval(self, spec_path: str, text: str, fm: dict) -> bool:
        ok = True
        recorded = fm.get("what-hash")
        actual = what_hash(text)
        if not isinstance(recorded, str) or recorded != actual:
            self.say(f"FAIL rule 8: {spec_path}: what-hash {recorded or '(empty)'} does not equal {actual}")
            ok = False
        for key in ("approved-by", "approved-commit"):
            value = fm.get(key)
            if value is None or str(value).strip() == "":
                self.say(f"FAIL rule 8: {spec_path}: {key} is empty")
                ok = False
        commit = str(fm.get("approved-commit") or "").strip()
        if commit:
            if not re.match(r"^[0-9a-fA-F]{4,64}$", commit) or not git_ok(
                "rev-parse", "--verify", "--quiet", f"{commit}^{{commit}}"
            ):
                self.say(f"FAIL rule 8: {spec_path}: approved-commit {commit} is not a commit")
                return False
            if not git_ok("merge-base", "--is-ancestor", commit, "HEAD"):
                self.say(f"FAIL rule 8: {spec_path}: approved-commit {commit} is not in the branch history")
                return False
            if git_ok("merge-base", "--is-ancestor", commit, self.mb):
                self.say(
                    f"FAIL rule 8: {spec_path}: approved-commit {commit} is an ancestor of the merge "
                    "base; the approval came before this branch"
                )
                return False
            old = show(commit, spec_path)
            if old is None:
                self.say(f"FAIL rule 8: {spec_path}: the spec does not exist at approved-commit {commit}")
                return False
            try:
                old_hash = what_hash(old)
            except InputError:
                old_hash = "(unreadable)"
            if old_hash != actual:
                self.say(
                    f"FAIL rule 8: {spec_path}: the WHAT text at approved-commit {commit} "
                    "is not the WHAT text now"
                )
                ok = False
        return ok

    # Rule 3 with no spec: fail, except the pointer-bump exception
    # (feat-council-pointer-bump D3, D14) and the bot exception (D34, D35).
    def no_spec(self, spec_path: str | None) -> bool:
        # D7: every path in a rule 3 message is printed with control
        # characters escaped.
        where = escape_controls(spec_path or "(branch name maps to no spec)")
        # D14: the pointer-bump test runs first, for every author.
        bump_ok, bump_reason, selected = pointer_bump(self.mb, self.paths, self.adapter)
        if bump_ok:
            subs = [p for p in selected if p in pointer_bumps(self.adapter)["submodules"]]
            self.say(f"PASS rule 3: no spec; pointer bump of {escape_controls(', '.join(subs))} "
                     "with pin lines only")
            return True
        # An exception that is off (no submodules declared) fails as today.
        note = ("" if bump_reason.startswith("(a)")
                else f"; not a pointer bump: {escape_controls(bump_reason)}")
        bots = self.adapter["bot_authors"]
        lockfiles = self.adapter["deps"]["lockfiles"]
        if self.author and self.author in bots:
            others = [p for p in self.paths if not matches(p, lockfiles)]
            if self.paths and not others:
                self.say(f"PASS rule 3: no spec at {where}; bot author {self.author} changes lock files only")
                return True
            self.say(
                f"FAIL rule 3: no spec at {where}; a bot pull request without a spec may change "
                f"lock files only ({escape_controls(', '.join(others)) or 'no changed paths'}){note}"
            )
            return False
        self.say(
            f"FAIL rule 3: no spec at {where}; every change needs a spec "
            f"(a Lite spec is short and skips Atlas){note}"
        )
        return False

    # Rule 2: an integration range (D20, D32).
    def range_specs(self) -> tuple[list[str], list[str]]:
        """v3 specs in the range: (checked, skipped). A spec is checked only
        when its WHAT hash changed in the range."""
        checked, skipped = [], []
        for p in self.paths:
            if not (fnmatch.fnmatchcase(p, f"{SPECS_DIR}/*.md") and "/" not in p[len(SPECS_DIR) + 1:]
                    and not Path(p).name.startswith("_") and head_has(p)):
                continue
            text = show("HEAD", p) or ""
            fm, _ = parse_frontmatter(text)
            if fm is None or "what-hash" not in fm:
                continue
            before = show(self.mb, p)
            try:
                before_hash = what_hash(before) if before is not None else None
            except InputError:
                before_hash = None
            if before_hash is not None and before_hash == what_hash(text):
                skipped.append(p)
            else:
                checked.append(p)
        return checked, skipped

    def check_range(self) -> bool:
        # D12: a valid pointer bump in the range is removed before the range
        # is classified. If the bump is not valid, nothing is removed.
        bump_ok, bump_reason, selected = pointer_bump(self.mb, self.paths, self.adapter,
                                                      all_paths=False)
        if bump_ok:
            self.say(f"SKIP rule 2: pointer bump of {', '.join(selected)} is not classified")
            self.paths = [p for p in self.paths if p not in selected]
        elif selected:
            self.say(f"NOTE rule 2: not a pointer bump: {bump_reason}")
        checked, skipped = self.range_specs()
        for p in skipped:
            self.say(f"SKIP rule 2: {p} changed only outside its WHAT sections")
        if not checked:
            result = self.classify(None)
            if result["diff_class"] == "Lite":
                self.say("PASS rule 2: integration range with no v3 spec; diff_class Lite")
                return True
            self.say(
                f"FAIL rule 2: integration range with no v3 spec, but diff_class is "
                f"{result['diff_class']} ({'; '.join(result['reasons'])})"
            )
            return False

        ok = True
        specs = []
        for p in checked:
            text, fm, spec_class, spec_surfaces = self.read_v3_spec(p)
            specs.append((p, fm, spec_class, spec_surfaces))
            # Rules 5 and 8 with the spec's own class and its own what-hash.
            spec_ok = self.check_reports(p, spec_class, hotfix=False)
            if spec_class != "Lite":
                spec_ok = self.check_approval(p, text, fm) and spec_ok
            if spec_ok:
                self.say(f"PASS rules 5, 8: {p} (class {spec_class})")
            ok = spec_ok and ok

        # Rule 6: the range's diff_class against the highest spec class.
        result = self.classify(None)
        type_min = max_class(*(compute_type_min(fm, self.paths, self.adapter) for _, fm, _, _ in specs))
        diff_class = max_class(result["diff_class"], type_min)
        top = max_class(*(cls for _, _, cls, _ in specs))
        if class_rank(top) < class_rank(diff_class):
            self.say(f"FAIL rule 6: integration range: the highest spec class {top} is lower "
                     f"than diff_class {diff_class}")
            ok = False

        # Rule 7: each class-raising surface is listed by at least one spec.
        listed = {s for _, _, _, surfaces in specs for s in surfaces}
        raising = [s for s in result["surfaces"]
                   if self.adapter["surfaces"][s]["critical"] or s == GATE_SURFACE]
        unlisted = [s for s in raising if s not in listed]
        if unlisted:
            self.say(f"FAIL rule 7: integration range: no spec lists the class-raising "
                     f"surfaces {', '.join(unlisted)}")
            ok = False

        if ok:
            self.say(f"PASS rule 2: integration branch, {len(specs)} v3 spec(s) pass "
                     f"(diff_class {diff_class}, highest spec class {top})")
        else:
            self.say("FAIL rule 2: integration branch; the range fails")
        return ok

    def run(self) -> bool:
        branch = self.branch
        # Rule 1: hotfix without a spec.
        if branch.startswith("hotfix/"):
            name = branch[len("hotfix/"):].replace("/", "-")
            spec_path = f"{SPECS_DIR}/fix-{name}.md"
            if not head_has(spec_path):
                return self.hotfix_without_spec(name)
            return self.check_spec(spec_path, hotfix=True)

        # Rule 2: integration branch (D20, D32), from the same repository only.
        if branch in self.adapter["integration_branches"] and not self.from_fork():
            return self.check_range()

        # Rule 3: spec lookup.
        name = spec_name_for_branch(branch)
        spec_path = f"{SPECS_DIR}/{name}.md" if name else None
        if spec_path is None or not head_has(spec_path):
            return self.no_spec(spec_path)
        return self.check_spec(spec_path, hotfix=False)


def cmd_check(args) -> int:
    adapter = load_adapter(args.adapter)
    pr_body = read_text_file(args.pr_body) if args.pr_body else None
    checker = Checker(args.base, args.branch, adapter, pr_body, author=args.author,
                      head_repo=args.head_repo, base_repo=args.base_repo)
    ok = checker.run()
    if args.json:
        print(json.dumps({"result": "pass" if ok else "fail", "messages": checker.messages}, indent=2))
    else:
        for message in checker.messages:
            print(message)
        print("council check: PASS" if ok else "council check: FAIL")
    return 0 if ok else 1


# --------------------------------------------------------------------------
# validate-adapter, hash, links
# --------------------------------------------------------------------------


def cmd_validate_adapter(args) -> int:
    data = load_toml(args.file)
    errors = adapter_errors(data)
    if errors:
        for error in errors:
            print(f"FAIL: {error}")
        return 1
    print(f"PASS: {args.file} is a valid adapter")
    return 0


def cmd_hash(args) -> int:
    print(what_hash(read_text_file(args.spec)))
    return 0


# A link target is `<...>` or a run of non-space characters in which
# parentheses are balanced one level deep, so `notes (draft).md` works.
LINK_RE = re.compile(
    r"!?\[[^\]]*\]\(\s*(<[^>]*>|(?:[^()\s]|\([^()\s]*\))+)(?:\s+(?:\"[^\"]*\"|'[^']*'))?\s*\)"
)
REF_RE = re.compile(r"^\s{0,3}\[[^\]]+\]:\s*(<[^>]*>|\S+)")
SCHEME_RE = re.compile(r"^[A-Za-z][A-Za-z0-9+.-]*:")
CODE_SPAN_RE = re.compile(r"(`+)(?:(?!\1).)+?\1")


def link_targets(text: str) -> list[str]:
    targets: list[str] = []
    in_fence = False
    for line in _normalize(text):
        if line.lstrip().startswith(("```", "~~~")):
            in_fence = not in_fence
            continue
        if in_fence:
            continue
        line = CODE_SPAN_RE.sub("", line)
        for m in LINK_RE.finditer(line):
            targets.append(m.group(1))
        m = REF_RE.match(line)
        if m:
            targets.append(m.group(1))
    return targets


def repo_root(start: Path) -> Path:
    proc = subprocess.run(["git", "rev-parse", "--show-toplevel"], cwd=str(start),
                          capture_output=True, text=True)
    if proc.returncode == 0 and proc.stdout.strip():
        return Path(proc.stdout.strip())
    return Path.cwd()


def exists_exact_case(start: Path, target: str) -> bool:
    """True if `target` (relative to `start`) exists with the exact case of
    every name in it. Linux CI is case-sensitive; Windows and macOS are not,
    so `exists()` alone would pass a link that breaks in CI. Only the names
    in the link are compared; `start` itself is taken as given."""
    current = start
    for part in target.replace("\\", "/").split("/"):
        if part in ("", "."):
            continue
        if part == "..":
            current = current.parent if current.name else current / ".."
            continue
        try:
            names = os.listdir(current if str(current) else ".")
        except OSError:
            return False
        if part not in names:
            return False
        current = current / part
    return current.exists()


def cmd_links(args) -> int:
    broken: list[str] = []
    for name in args.files:
        path = Path(name)
        text = read_text_file(str(path))
        for raw in link_targets(text):
            target = raw[1:-1] if raw.startswith("<") and raw.endswith(">") else raw
            if not target or target.startswith("#") or SCHEME_RE.match(target):
                continue
            target = unquote(target.split("#", 1)[0].split("?", 1)[0])
            if not target:
                continue
            if target.startswith("/"):
                start = repo_root(path.parent if str(path.parent) else Path.cwd())
                target = target.lstrip("/")
            else:
                start = path.parent
            if not exists_exact_case(start, target):
                broken.append(f"{name}: broken link: {raw}")
    for line in broken:
        print(line)
    if broken:
        print(f"links: FAIL ({len(broken)} broken)")
        return 1
    print("links: PASS")
    return 0


# --------------------------------------------------------------------------
# CLI
# --------------------------------------------------------------------------


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(prog="council.py", description="Council gate script (v3).")
    sub = parser.add_subparsers(dest="command", required=True)

    p = sub.add_parser("hash", help="print the what-hash of a spec, or v2")
    p.add_argument("spec")
    p.set_defaults(func=cmd_hash)

    p = sub.add_parser("classify", help="classify a diff or a planned file list")
    group = p.add_mutually_exclusive_group(required=True)
    group.add_argument("--diff", metavar="BASE")
    group.add_argument("--plan", metavar="FILE_LIST")
    p.add_argument("--spec")
    p.add_argument("--adapter", default="aidlc.toml")
    p.add_argument("--json", action="store_true")
    p.set_defaults(func=cmd_classify)

    p = sub.add_parser("check", help="the CI gate")
    p.add_argument("--base", required=True)
    p.add_argument("--branch", required=True)
    p.add_argument("--adapter", default="aidlc.toml")
    p.add_argument("--pr-body")
    p.add_argument("--author", help="pull request author login (bot exception)")
    p.add_argument("--head-repo", help="owner/name of the head repository")
    p.add_argument("--base-repo", help="owner/name of the base repository")
    p.add_argument("--json", action="store_true")
    p.set_defaults(func=cmd_check)

    p = sub.add_parser("validate-adapter", help="schema check of an adapter")
    p.add_argument("file")
    p.set_defaults(func=cmd_validate_adapter)

    p = sub.add_parser("links", help="check relative Markdown links")
    p.add_argument("files", nargs="+")
    p.set_defaults(func=cmd_links)
    return parser


def main(argv=None) -> int:
    args = build_parser().parse_args(argv)
    try:
        return args.func(args)
    except InputError as exc:
        print(f"council.py: input error: {exc}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
        sys.stderr.reconfigure(encoding="utf-8")
    sys.exit(main())
