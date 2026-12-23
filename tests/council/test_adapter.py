"""`council.py validate-adapter <file>` and the two real adapters.

Spec: Part 2 adapter keys, D2, D4, D5, D11; acceptance "validate-adapter
rejects allow_v2 = ["normal"]" and "[tests] exclude".
"""

import fnmatch
import tempfile
import tomllib
import unittest
from pathlib import Path

from helpers import FIXTURES, assert_fail, assert_input_error, IS_KIT, KIT_ROOT, VALID_ADAPTER, describe, run_council

VALID_TEXT = VALID_ADAPTER.read_text(encoding="utf-8")


def flatten(value):
    if isinstance(value, dict):
        for v in value.values():
            yield from flatten(v)
    elif isinstance(value, list):
        for v in value:
            yield from flatten(v)
    else:
        yield value


class ValidateAdapterTest(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory(prefix="council-adapter-", ignore_cleanup_errors=True)
        self.dir = Path(self._tmp.name)

    def tearDown(self):
        self._tmp.cleanup()

    def validate_text(self, text: str):
        path = self.dir / "aidlc.toml"
        path.write_text(text, encoding="utf-8")
        return run_council(["validate-adapter", path])

    def test_valid_fixture_passes(self):
        proc = run_council(["validate-adapter", VALID_ADAPTER])
        self.assertEqual(proc.returncode, 0, describe(proc))

    def test_allow_v2_normal_is_rejected(self):
        proc = run_council(["validate-adapter", FIXTURES / "adapter-allow-v2-normal.toml"])
        assert_fail(self, proc)
        self.assertIn("allow_v2", proc.stdout + proc.stderr)

    def test_allow_v2_critical_is_rejected(self):
        text = VALID_TEXT.replace('allow_v2 = ["lite"]', 'allow_v2 = ["lite", "critical"]')
        self.assertNotEqual(text, VALID_TEXT)
        proc = self.validate_text(text)
        assert_fail(self, proc)

    def test_allow_v2_lite_only_or_empty_is_accepted(self):
        text = VALID_TEXT.replace('allow_v2 = ["lite"]', "allow_v2 = []")
        proc = self.validate_text(text)
        self.assertEqual(proc.returncode, 0, describe(proc))

    def test_ui_evidence_manual_is_accepted(self):
        text = VALID_TEXT.replace('ui_evidence = "none"', 'ui_evidence = "manual"')
        proc = self.validate_text(text)
        self.assertEqual(proc.returncode, 0, describe(proc))  # roadmap: playwright | manual | none

    def test_ui_evidence_unknown_is_rejected(self):
        text = VALID_TEXT.replace('ui_evidence = "none"', 'ui_evidence = "screenshots"')
        proc = self.validate_text(text)
        self.assertEqual(proc.returncode, 1, describe(proc))

    def test_missing_gate_files_table_is_rejected(self):
        start = VALID_TEXT.index("[gate_files]")
        end = VALID_TEXT.index("[tests]")
        proc = self.validate_text(VALID_TEXT[:start] + VALID_TEXT[end:])
        assert_fail(self, proc)

    def test_bot_author_without_bot_suffix_is_rejected(self):
        # D35: a bot_authors entry must end in "[bot]".
        self.assertIn('bot_authors = ["dependabot[bot]"]', VALID_TEXT)
        text = VALID_TEXT.replace('bot_authors = ["dependabot[bot]"]',
                                  'bot_authors = ["dependabot[bot]", "mallory"]')
        proc = self.validate_text(text)
        assert_fail(self, proc)
        self.assertIn("bot_authors", proc.stdout + proc.stderr)

    def test_bot_authors_must_be_a_list(self):
        text = VALID_TEXT.replace('bot_authors = ["dependabot[bot]"]', 'bot_authors = "dependabot[bot]"')
        proc = self.validate_text(text)
        assert_fail(self, proc)

    def test_lockfiles_key_is_required(self):
        self.assertIn('lockfiles = ["package-lock.json"]', VALID_TEXT)
        text = VALID_TEXT.replace('lockfiles = ["package-lock.json"]\n', "")
        proc = self.validate_text(text)
        assert_fail(self, proc)
        self.assertIn("lockfiles", proc.stdout + proc.stderr)

    def test_bot_prefixes_key_is_rejected(self):
        # D30/D34: bot_prefixes is removed; the branch name is not trusted.
        text = VALID_TEXT.replace('bot_authors = ["dependabot[bot]"]',
                                  'bot_authors = ["dependabot[bot]"]\nbot_prefixes = ["dependabot/"]')
        proc = self.validate_text(text)
        assert_fail(self, proc)
        self.assertIn("bot_prefixes", proc.stdout + proc.stderr)

    def test_invalid_toml_is_input_error(self):
        proc = self.validate_text("[project\nname = ")
        assert_input_error(self, proc)

    def test_missing_file_is_input_error(self):
        proc = run_council(["validate-adapter", self.dir / "nope.toml"])
        assert_input_error(self, proc)


def _without_pointer_table(text):
    """The adapter text with any `[pointer_bumps]` table removed."""
    import re

    header = re.compile(r"^\[[A-Za-z0-9_.-]+\]\s*$")
    out, skipping = [], False
    for line in text.splitlines(keepends=True):
        if line.strip() == "[pointer_bumps]":
            skipping = True
            continue
        if skipping and header.match(line):
            skipping = False
        if not skipping:
            out.append(line)
    return "".join(out)


GOOD_POINTER_KEYS = {
    "submodules": '["modules/compass"]',
    "pin_files": '["server/src/db/compassMigrate.test.js"]',
    "pin_line_patterns": "['const PINNED_COMPASS_MIGRATION_COUNT = \\d+;', '\\s*\"\\d{3}_[a-z0-9_]+\\.sql\",?']",
}


class PointerBumpsAdapterTest(unittest.TestCase):
    """Spec feat-council-pointer-bump D2, D6: the [pointer_bumps] table."""

    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory(prefix="council-adapter-", ignore_cleanup_errors=True)
        self.dir = Path(self._tmp.name)
        self.base = _without_pointer_table(VALID_TEXT).rstrip("\n") + "\n"

    def tearDown(self):
        self._tmp.cleanup()

    def validate(self, **overrides):
        keys = dict(GOOD_POINTER_KEYS)
        for key, value in overrides.items():
            if value is None:
                keys.pop(key, None)
            else:
                keys[key] = value
        table = "\n[pointer_bumps]\n" + "".join(f"{k} = {v}\n" for k, v in keys.items())
        path = self.dir / "aidlc.toml"
        path.write_text(self.base + table, encoding="utf-8")
        return run_council(["validate-adapter", path])

    def assert_rejected(self, proc):
        assert_fail(self, proc)
        self.assertIn("pointer_bumps", proc.stdout + proc.stderr, describe(proc))

    def test_full_table_is_accepted(self):
        proc = self.validate()
        self.assertEqual(proc.returncode, 0, describe(proc))

    def test_empty_table_is_accepted(self):
        proc = self.validate(submodules="[]", pin_files="[]", pin_line_patterns="[]")
        self.assertEqual(proc.returncode, 0, describe(proc))

    def test_absent_table_is_accepted(self):
        path = self.dir / "aidlc.toml"
        path.write_text(self.base, encoding="utf-8")
        proc = run_council(["validate-adapter", path])
        self.assertEqual(proc.returncode, 0, describe(proc))

    # D6
    def test_non_list_values_are_rejected(self):
        for key in ("submodules", "pin_files", "pin_line_patterns"):
            with self.subTest(key=key):
                self.assert_rejected(self.validate(**{key: '"modules/compass"'}))

    def test_non_string_entries_are_rejected(self):
        for key in ("submodules", "pin_files", "pin_line_patterns"):
            with self.subTest(key=key):
                self.assert_rejected(self.validate(**{key: "[1]"}))

    def test_pattern_that_does_not_compile_is_rejected(self):
        self.assert_rejected(self.validate(pin_line_patterns="['const (']"))

    def test_pin_files_without_patterns_is_rejected(self):
        self.assert_rejected(self.validate(pin_line_patterns="[]"))

    def test_path_in_both_lists_is_rejected(self):
        self.assert_rejected(self.validate(pin_files='["modules/compass"]'))

    def test_submodule_path_that_is_a_gate_file_is_rejected(self):
        self.assert_rejected(self.validate(submodules='["CLAUDE.md"]'))

    def test_pin_file_that_is_a_gate_file_is_rejected(self):
        self.assert_rejected(self.validate(pin_files='[".claude/pins.js"]'))

    def test_unknown_key_is_rejected(self):
        # The first key is the one that the dropped online check used (D6).
        for key, value in (("submodule_" + "branch", '"main"'), ("pin_globs", "[]")):
            with self.subTest(key=key):
                proc = self.validate(**{key: value})
                self.assert_rejected(proc)
                self.assertIn(key, proc.stdout + proc.stderr, describe(proc))


class RunnerExcludeTest(unittest.TestCase):
    """G-COR-4: tests/council.sh reads `[tests] exclude` from the adapter."""

    CANARY = "tests/council/fixtures/excluded/test_canary.py"

    def list_tests(self, adapter=None):
        import os
        import subprocess
        from helpers import find_bash

        env = dict(os.environ)
        env.pop("COUNCIL_ADAPTER", None)
        if adapter is not None:
            env["COUNCIL_ADAPTER"] = str(adapter)
        proc = subprocess.run(
            [find_bash(), "--noprofile", "--norc", str(KIT_ROOT / "tests" / "council.sh"), "--list"],
            cwd=str(KIT_ROOT), env=env, capture_output=True, text=True,
            encoding="utf-8", errors="replace", timeout=120,
        )
        self.assertEqual(proc.returncode, 0, describe(proc))
        return [ln.strip().replace("\\", "/") for ln in proc.stdout.splitlines() if ln.strip()]

    def test_default_run_skips_excluded_paths(self):
        listed = self.list_tests()
        self.assertIn("tests/council/test_check.py", listed)
        self.assertNotIn(self.CANARY, listed)

    def test_exclude_is_what_skips_the_canary(self):
        with tempfile.TemporaryDirectory(prefix="council-runner-", ignore_cleanup_errors=True) as tmp:
            adapter = Path(tmp) / "aidlc.toml"
            adapter.write_text(VALID_TEXT.replace('exclude = ["tests/fixtures/**"]', "exclude = []"),
                               encoding="utf-8")
            self.assertIn(self.CANARY, self.list_tests(adapter))


@unittest.skipUnless(IS_KIT, "kit-only: reads the kit's own adapters")
class KitAdaptersTest(unittest.TestCase):
    def load(self, name):
        path = KIT_ROOT / name
        self.assertTrue(path.is_file(), f"{name} is missing")
        with open(path, "rb") as fh:
            return tomllib.load(fh)

    def test_both_adapters_validate(self):
        for name in ("aidlc.toml", "aidlc.kit.toml"):
            with self.subTest(adapter=name):
                proc = run_council(["validate-adapter", KIT_ROOT / name])
                self.assertEqual(proc.returncode, 0, describe(proc))

    def test_gate_files_surface_includes_security_lens(self):
        # The gate script reads PR bodies and runs git; acceptance needs the security lens.
        for name in ("aidlc.toml", "aidlc.kit.toml"):
            lenses = self.load(name)["surfaces"]["gate-files"]["lenses"]
            self.assertIn("security", lenses, name)

    def test_kit_regression_runs_the_named_file(self):
        # CI substitutes a full path into {test}; a -p filename pattern never matches a path.
        cmd = self.load("aidlc.kit.toml")["commands"]["regression"]
        self.assertIn("{test}", cmd)
        self.assertNotIn("-p {test}", cmd)

    def test_template_adapter_has_no_ui_evidence(self):
        self.assertEqual(self.load("aidlc.toml").get("ui_evidence"), "none")  # D5

    def test_budget_and_timeout_values(self):
        for name in ("aidlc.toml", "aidlc.kit.toml"):
            with self.subTest(adapter=name):
                cost = self.load(name)["cost"]
                self.assertEqual(cost.get("agent_timeout_minutes"), 15)  # D4
                values = set(flatten(cost))
                for budget in (200_000, 800_000, 1_500_000):  # D2
                    self.assertIn(budget, values)

    def test_adapters_declare_every_part2_key(self):
        for name in ("aidlc.toml", "aidlc.kit.toml"):
            data = self.load(name)
            for key in ("project", "commands", "surfaces", "gate_files", "tests", "types",
                        "deps", "integration_branches", "models", "cost", "lenses",
                        "ui_evidence", "allow_v2"):
                with self.subTest(adapter=name, key=key):
                    self.assertIn(key, data)
            with self.subTest(adapter=name, key="rule_headings"):
                self.assertTrue(data["gate_files"].get("rule_headings"))
            with self.subTest(adapter=name, key="ask_first"):
                self.assertIn("ask_first", data["project"])

    def test_gate_files_cover_d9_paths(self):
        globs = self.load("aidlc.kit.toml")["gate_files"]["globs"]
        for path in ("scripts/council.py", "aidlc.toml", "aidlc.kit.toml",
                     "tests/council/test_check.py", ".github/workflows/kit.yml",
                     ".github/workflows/ci.yml", ".github/pull_request_template.md",
                     "ONBOARDING.md", ".github/CODEOWNERS"):
            with self.subTest(path=path):
                self.assertTrue(any(fnmatch.fnmatch(path, g) for g in globs), path)

    def test_both_adapters_declare_bot_keys(self):
        # D35: bot_authors and [deps] lockfiles; lockfiles never list a manifest
        # that a lockfile-only bot change could hide behind.
        for name in ("aidlc.toml", "aidlc.kit.toml"):
            with self.subTest(adapter=name):
                data = self.load(name)
                self.assertIn("bot_authors", data)
                self.assertNotIn("bot_prefixes", data)
                self.assertIn("lockfiles", data["deps"])
                for lock in data["deps"]["lockfiles"]:
                    self.assertFalse(lock.endswith("package.json"), lock)

    def test_adapters_and_fixtures_declare_an_empty_pointer_bumps_table(self):
        # feat-council-pointer-bump D10.
        for path in (KIT_ROOT / "aidlc.toml", KIT_ROOT / "aidlc.kit.toml",
                     *sorted(FIXTURES.glob("adapter-*.toml"))):
            with self.subTest(adapter=path.name):
                with open(path, "rb") as fh:
                    table = tomllib.load(fh).get("pointer_bumps")
                self.assertIsInstance(table, dict, f"{path.name} has no [pointer_bumps]")
                self.assertEqual(table.get("submodules"), [])
                self.assertEqual(table.get("pin_files"), [])
                self.assertEqual(table.get("pin_line_patterns"), [])
                self.assertEqual(set(table), {"submodules", "pin_files", "pin_line_patterns"})

    def test_kit_adapter_excludes_fixture_tests(self):
        exclude = self.load("aidlc.kit.toml")["tests"]["exclude"]
        for path in ("tests/council/fixtures/seeded-bug/test_slug.py",
                     "tests/council/fixtures/excluded/test_canary.py"):
            with self.subTest(path=path):
                self.assertTrue(any(fnmatch.fnmatch(path, g) for g in exclude), path)


if __name__ == "__main__":
    unittest.main()
