---
type: feat
class: Normal
surfaces: []
breaking: false
what-hash:
approved-by:
approved-commit:
atlas-rounds: 0
regression-test:
---

# Spec: <short title>

<!-- v3 Council spec template, used by /convene. The v2 template for /ship
  is docs/specs/_TEMPLATE.md; it does not change.

  Frontmatter:
  - type: one of feat, fix, refactor, perf, chore, ci, docs, test, revert.
    The file name is docs/specs/<type>-<kebab-name>.md and the branch is
    <type>/<kebab-name> (a hotfix uses hotfix/<kebab-name> with type fix).
  - class: Lite, Normal, or Critical. Use `python scripts/council.py
    classify --plan <file-list>`. Atlas and Argus can raise it; nobody
    lowers it.
  - surfaces: the adapter surfaces the change touches, for example
    [api, docs]. CI fails if the diff touches a surface that is not listed.
  - breaking: true for a breaking change. It also needs "!" in the commit
    prefix and a Rollout and rollback section.
  - what-hash, approved-by, approved-commit: leave empty. /convene writes
    them when the human approves the spec (step 2a).
  - atlas-rounds: the number of Atlas (spec gate) rounds so far.
  - regression-test: fix specs only. The path of the repro test. Delete
    the key for other types.

  Keep only the sections for this spec's type. Each section says which
  types keep it. Delete this comment when done. -->

- **Date:**
- **Author:**
- **Branch:** `<type>/<kebab-name>`, based on `<base>` @ `<sha>`

## What & why
<!-- All types. One or two sentences: what changes and what problem it
  solves. revert: which PR is reverted and why. -->

## Decisions
<!-- All types except docs and test. One row per decision, with its
  source tag: [you], [rule], [code: path], [doc: path], [std: id],
  [general]. Accepted risks go here with the human's reason. -->

| # | Decision | Source |
| --- | --- | --- |
| D1 | | |

## Scope
<!-- feat, fix, refactor, perf, chore, ci. -->
- In scope:
- Out of scope:

## Reproduction
<!-- fix only. The repro report from Crew (builder):
  docs/reviews/<spec-name>-repro.md. The failing test, the inputs that
  trigger the bug, and the inputs that do not. -->

## Expected vs actual
<!-- fix only. -->
- Expected:
- Actual:

## Root cause
<!-- fix only. The cause, pinned to path:line, with the evidence from the
  reproduction. Atlas (spec gate) rejects a guessed root cause. Also say
  whether the same defect exists at other call sites. -->

## Blast radius
<!-- fix only. What else uses the code that the fix changes. -->

## No behavior change
<!-- refactor only. State "no behavior change", how it is proven (existing
  tests unchanged; characterization tests if coverage is weak), and the
  scope boundary. -->

## Measurement
<!-- perf only. Baseline, target, and method: before and after numbers
  from the same method and environment. Name the trade-offs (staleness,
  memory, consistency). -->

## Acceptance criteria (this is "done")
<!-- feat, fix, refactor, perf, chore, ci. Each item can be checked by a
  test or a command. -->
- [ ] ...
- [ ] Tests written and passing
- [ ] Human review complete

## Design
<!-- feat with user-facing changes only. Follows docs/UI-GUIDELINES.md. -->

## Rollout and rollback
<!-- feat, fix, refactor, perf, ci, revert. Required for Critical and for
  breaking: true. How the change reaches users (flag, off switch) and how
  to undo it. revert: say if a migration is reverted. -->

## Risks & edge cases
<!-- All types except docs and test. -->

| Risk | Mitigation |
| --- | --- |
| | |

## Test plan
<!-- feat, fix, refactor, perf, chore, ci. -->
- Unit:
- Integration:
- Manual check before deploy:

## Cost analysis
<!-- feat, refactor, perf. -->
- **Effort:**
- **Cost of NOT doing it:**
- **Patch vs refactor vs revamp:** compare the options and pick one.

## Implementation plan
<!-- Written by Sage (advisor) in step 3. The human may redline it. This
  heading line must stay exactly "## Implementation plan": the what-hash
  ends at it. Put notes on the next line, never on the heading line. -->
### Design (user-facing changes only)
### Changes, in order
1. `<path>` — create | modify — what and why
### Flow
### Out of plan

## Council status
- [ ] 1 branch
- [ ] 2 spec
- [ ] 2a spec gate, round 1: <verdict> (`docs/reviews/<spec-name>-atlas-r1.md`)
- [ ] 2a human approval: <name>, <date>, reviewed commit `<sha>` (`what-hash` written)
- [ ] 3 implementation plan
- [ ] 4 failing tests (fail confirmed for the spec's reason)
- [ ] 5 implement (tests green)
- [ ] 6 verify (adapter commands green; classify on the diff)
- [ ] 6a code gate: <lenses> (`docs/reviews/<spec-name>-argus-<lens>.md`)
- [ ] 7 PR opened: <url>
- [ ] 8 CI green
Stopped at: —. Resume: /convene resume <branch>
