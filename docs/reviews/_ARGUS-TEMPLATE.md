# Argus (code gate) review — <spec title> — lens: <LENS>

<!-- Template for an Argus (code gate) report. The agent prompt is
  .claude/agents/council-argus.md, and the rubric for each lens is
  docs/rubrics/<LENS>.md. /convene saves each report as
  docs/reviews/<spec-name>-argus-<LENS>.md (fix-loop re-run:
  <spec-name>-argus-<LENS>-r2.md). Reports are append-only: never edit a
  saved report. Sage fills the four metadata lines; Argus writes the rest.
  Delete this comment in a saved report. -->

- **Date:** <YYYY-MM-DD>
- **Diff:** `<base>...<head sha>` (branch `<branch>`), spec `docs/specs/<spec-name>.md`
- **Prompt:** `.claude/agents/council-argus.md`, rubric `docs/rubrics/<LENS>.md`, `ui_evidence: <value>`
- **Cost:** <tokens or "not shown">, <minutes>

**Verdict:** PASS | PASS_WITH_ADVISORIES | FAIL
**Reviewer must clear before approving:** yes | no (lens is <critical|advisory>)

## Findings
| ID | Severity | Rubric item | Finding (input → failure → who is affected) | Evidence | Suggested fix |
|---|---|---|---|---|---|
| G-<LENS>-1 | blocker \| major \| minor | <rubric ID> | ... | `path:line` | ... |

## Rubric coverage
| Item | Result | What I checked |
|---|---|---|

## Type and scope check
- ...

## Outside my lens (no severity)
- `path:line` — one line

## Previous report follow-up (fix-loop re-run only)
| ID | Status | Note |
|---|---|---|
| G-<LENS>-1 | RESOLVED \| OPEN | ... |
