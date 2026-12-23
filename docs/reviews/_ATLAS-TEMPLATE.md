# Atlas (spec gate) review — <spec title> (round <N>)

<!-- Template for an Atlas (spec gate) report. The agent prompt is
  .claude/agents/council-atlas.md. /convene saves each report as
  docs/reviews/<spec-name>-atlas-r<N>.md (round-2 blind pass:
  <spec-name>-atlas-r2-blind.md). Reports are append-only: never edit a
  saved report. Sage fills the four metadata lines; Atlas writes the rest.
  Delete this comment in a saved report. -->

- **Date:** <YYYY-MM-DD>
- **Spec:** `docs/specs/<spec-name>.md` @ `<commit>` (branch `<branch>`)
- **Prompt:** `.claude/agents/council-atlas.md`, `ADAPTER_PATH: <path or none>`
- **Cost:** <tokens or "not shown">, <minutes>

**Verdict:** READY | REVISE | REJECT
**Type / class:** claimed <type>/<class> → confirmed <type>/<class> (<reason if changed>)
**One-line reason:** ...

## Findings
| ID | Severity | Check | Finding | Evidence | Kind | Closing condition / options |
|---|---|---|---|---|---|---|
| A1 | blocker \| major \| minor | <checklist item> | ... | `path:line` or spec "<quote>" | single \| choice | ... |

## Checklist
| # | Item | Result | What I checked |
|---|---|---|---|
| 1 | Fits the codebase | | |
| 2 | Goals are clear | | |
| 3 | Scope is bounded | | |
| 4 | Risks are named | | |
| 5 | Plan is buildable | | |
| <type> | <type check> | | |

## Not mentioned by the spec but affected
- `path` — why

## Round-1 follow-up (round 2 only)
| ID | Status | Note |
|---|---|---|
| A1 | RESOLVED \| PARTIAL \| OPEN | ... |
