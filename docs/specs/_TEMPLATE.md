# Spec: <short title>

- **Type:** feature | fix | refactor
- **Date:**
- **Author:**
- **Branch:**

## What & why
One or two sentences. What is changing and what problem it solves.

## Scope
- In scope:
- Out of scope:

## Acceptance criteria (this is "done")
- [ ] ...
- [ ] ...
- [ ] Tests written and passing
- [ ] Human review complete

## Affected areas
<!-- adapt rows to the project's actual surfaces -->
- Frontend:
- API endpoints:
- Database / migrations:
- Background jobs / integrations:

## Risks & edge cases
What could break? What are the tricky failure modes? (Empty states, timeouts,
external dependencies being down, migration on live data, auth edge cases.)

## Test plan
- Unit:
- Integration:
- Manual check before deploy:

## Rollback plan
How do we undo this if it goes wrong in production?

## Cost analysis
Fill honestly — this section exists to stop both gold-plating and false economy.

- **Effort:** rough size (hours/days), and what dominates it (code, tests,
  migration, review risk).
- **Cost of NOT doing it:** what it costs to live with the status quo
  (recurring toil, perf, risk, user pain). "Nothing" is a valid answer —
  then question the spec.
- **Patch vs refactor vs revamp** — if more than one approach exists,
  compare before writing code:

  | | Patch (minimal) | Refactor | Revamp/rewrite |
  | --- | --- | --- | --- |
  | Effort | | | |
  | Blast radius (files/tests touched) | | | |
  | Debt left behind | | | |
  | When it pays off | | | |

  Pick one, say why. Default to the smallest option that doesn't have to be
  redone within a quarter; escalate to refactor/revamp only when the row
  "debt left behind" of the patch is worse than the extra effort.
