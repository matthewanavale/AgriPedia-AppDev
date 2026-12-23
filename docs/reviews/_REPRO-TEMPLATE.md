# Crew (builder) report — <symptom, short> (repro)

<!-- Template for a Crew (builder) repro report. The agent prompt is
  .claude/agents/council-crew.md (MODE: repro). /convene saves the report
  as docs/reviews/<branch-name>-repro.md, for example
  docs/reviews/fix-slug-double-hyphen-repro.md. Reports are append-only.
  Sage reads this report to find the root cause and writes the fix spec.
  The failing test becomes the spec's regression-test. Delete this comment
  in a saved report. -->

- **Date:** <YYYY-MM-DD>
- **Branch / last commit:** `fix/<name>` @ `<sha>`
- **Prompt:** `.claude/agents/council-crew.md`, `MODE: repro`

**Status:** REPRODUCED | CANNOT_REPRODUCE

## Symptom (as reported)

> <SYMPTOM, quoted exactly>

## Hypotheses

| # | Hypothesis | Test | Result (run 1 / run 2) |
| --- | --- | --- | --- |
| H1 | <how the symptom could be triggered> | `<test file>::<test name>` | fail / fail |

## Failing test

- **File:** `<path>` (test files and fixtures only; no production code changed)
- **Command:** `<the adapter's regression command with {test} filled in>`
- **Fails for the symptom's reason:** yes | no — <one line>

```text
<failing output, trimmed to the assertion and the stack trace>
```

## Evidence

- **Inputs that trigger the bug:** ...
- **Inputs that do not:** ...
- **Environment:** <OS, runtime version, relevant config>

## Suspect code (unproven)

- `path:line` — suspect, unproven. <one line: why it looks related>

## Tried (CANNOT_REPRODUCE only)

- <each attempt, with its test and its result>
