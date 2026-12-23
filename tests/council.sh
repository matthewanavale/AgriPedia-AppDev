#!/usr/bin/env bash
# Runs the scripts/council.py unit tests (tests/council/**/test_*.py).
#
# Discovery reads `[tests] exclude` from the adapter: $COUNCIL_ADAPTER if
# set, else aidlc.kit.toml if it exists, else aidlc.toml. A test file whose
# path matches an exclude glob is skipped. The kit and the template adapter
# exclude tests/council/fixtures/**; fixtures/excluded/test_canary.py fails
# if it is ever discovered.
#
# Usage: bash tests/council.sh [--list] [-v] [-f] [-k PATTERN] [TEST_NAME ...]
#   --list      print the test files that discovery finds, and run nothing
#   TEST_NAME   for example test_check or test_check.Rule1HotfixWithoutSpecTest
set -euo pipefail
trap 'echo "Check failed: ${BASH_SOURCE[0]}:${LINENO}" >&2' ERR

cd "$(dirname "${BASH_SOURCE[0]}")/.."

if [ -n "${PYTHON:-}" ]; then
  py="$PYTHON"
elif command -v python >/dev/null 2>&1; then
  py=python
else
  py=python3
fi

"$py" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 11) else "Python 3.11+ is required")'

"$py" - "$@" <<'PY'
import argparse
import fnmatch
import importlib.util
import os
import sys
import tomllib
import unittest
from pathlib import Path

parser = argparse.ArgumentParser(prog="tests/council.sh")
parser.add_argument("--list", action="store_true")
parser.add_argument("-v", "--verbose", action="store_true")
parser.add_argument("-f", "--failfast", action="store_true")
parser.add_argument("-k", dest="patterns", action="append")
parser.add_argument("names", nargs="*")
args = parser.parse_args()

adapter = os.environ.get("COUNCIL_ADAPTER") or (
    "aidlc.kit.toml" if Path("aidlc.kit.toml").is_file() else "aidlc.toml"
)
try:
    with open(adapter, "rb") as fh:
        exclude = tomllib.load(fh)["tests"]["exclude"]
except (OSError, tomllib.TOMLDecodeError, KeyError, TypeError) as exc:
    sys.exit(f"tests/council.sh: cannot read [tests] exclude from {adapter}: {exc}")

root = Path("tests/council")
files = []
for path in sorted(root.rglob("test_*.py")):
    rel = path.as_posix()
    if "__pycache__" in path.parts or any(fnmatch.fnmatchcase(rel, g) for g in exclude):
        continue
    files.append(path)

if args.list:
    for path in files:
        print(path.as_posix())
    sys.exit(0)

sys.path.insert(0, str(root))
loader = unittest.TestLoader()
if args.patterns:
    loader.testNamePatterns = [p if "*" in p else f"*{p}*" for p in args.patterns]
suite = unittest.TestSuite()
if args.names:
    suite.addTests(loader.loadTestsFromNames(args.names))
else:
    for path in files:
        if path.parent == root:
            suite.addTests(loader.loadTestsFromName(path.stem))
            continue
        # A test file below tests/council/ that no exclude glob matches.
        name = "council_" + "_".join(path.relative_to(root).with_suffix("").parts)
        spec = importlib.util.spec_from_file_location(name, path)
        module = importlib.util.module_from_spec(spec)
        sys.modules[name] = module
        spec.loader.exec_module(module)
        suite.addTests(loader.loadTestsFromModule(module))

runner = unittest.TextTestRunner(verbosity=2 if args.verbose else 1, failfast=args.failfast)
sys.exit(0 if runner.run(suite).wasSuccessful() else 1)
PY
