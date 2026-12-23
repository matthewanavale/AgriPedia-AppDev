# Audit <NNN> — <area>: <title>

<!-- Template for an audit record. /audit copies it to
  docs/audit/<NNN>-<area>-<title>.md. Records are append-only: never edit
  or overwrite a past record. A recheck is a new file that links the one it
  supersedes. See docs/audit/README.md. Delete this comment in a record. -->

- **Date:** <YYYY-MM-DD>
- **Commit audited:** `<sha>` (branch `<branch>`)
- **Supersedes:** none | `docs/audit/<NNN>-<area>-<title>.md` (make it a relative link in a record)
- **Auditors:** Argus (code gate), audit mode, lenses: <lenses>. Atlas (spec gate), verify mode.

## Brief

<!-- Written by Sage (advisor) from the human's answers. No opinions. -->

- **Scope:** `<paths>`
- **Lenses:** <lenses>
- **Standards:** <named standards, or "the rubrics in docs/rubrics/">
- **Depth:** quick scan | full review
- **Out of scope:** ...

## Findings

| ID | Lens | Severity | Finding | Evidence | Files | Proposed type | Atlas status | Reason (FALSE_POSITIVE, NEEDS_HUMAN) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| SEC-1 | security | blocker \| major \| minor | ... | `path:line` | `path` | fix \| refactor \| chore \| ... | CONFIRMED \| FALSE_POSITIVE \| NEEDS_HUMAN | ... |

**Counts:** CONFIRMED <a>, FALSE_POSITIVE <b>, NEEDS_HUMAN <c>.

**File overlap** (from Atlas): <finding IDs that change the same files, or "none">

## Triage

<!-- The human's decision for each CONFIRMED and NEEDS_HUMAN finding. Each
  "fix now" group is one separate /convene run. The human starts them one
  at a time. -->

| Finding IDs | Decision | Reason |
| --- | --- | --- |
| SEC-1 | fix now \| fix later \| accepted risk | ... |

**`/convene` runs (one at a time):**
1. `/convene fix <summary>` — type `fix`, findings SEC-1, files `path`

## Agent reports

<!-- Paste each Argus and Atlas report as written. Do not edit them. -->

### Argus (code gate) — lens: <lens>

### Atlas (spec gate) — verify
