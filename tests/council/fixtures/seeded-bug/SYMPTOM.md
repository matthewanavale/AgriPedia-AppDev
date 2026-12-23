# Seeded bug: symptom report

This is the bug report that `/convene fix` gives to Crew in `repro` mode.

> `slugify("Hello  World")` (two spaces) returns `hello--world`. The
> expected slug is `hello-world`. Titles with leading or trailing spaces
> also give a slug that starts or ends with `-`.

Code: `slug.py` in this folder. Tests that Crew writes here are fixtures.
The kit adapter lists `tests/council/fixtures/**` in `[tests] exclude`, so
`tests/council.sh` never runs them.
