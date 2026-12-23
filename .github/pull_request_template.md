## Summary

<!-- What changes and why, in ASD-STE100. Name the spec. -->

- **Spec:** `docs/specs/<type>-<name>.md`
- **Type / class:** `<type>` / Lite | Normal | Critical (from `python scripts/council.py classify --diff <base>`)
- **Command:** `/convene` (v3) | `/ship` (v2, Lite only)
- **Stacked on:** none | #<parent PR>

## Council reports (v3)

<!-- Delete this section for a v2 /ship PR. -->

| Gate | Report | Verdict |
| --- | --- | --- |
| Atlas (spec gate) | `docs/reviews/<spec-name>-atlas-r1.md` | READY / REVISE / REJECT |
| Spec approval | `approved-by`, `approved-commit` in the spec | — |
| Argus (code gate), lens `<lens>` | `docs/reviews/<spec-name>-argus-<lens>.md` | PASS / PASS_WITH_ADVISORIES / FAIL |

**Lenses not reviewed** (dropped by the lens cap): none | `<lens>`, ...

**UI evidence:** `ui_evidence = <value>`. With `none`: no visual check.

## Reviewer checklist

<!-- One item for each blocker in a critical lens (security, data-safety,
  ops-safety). The human reviewer ticks each one before approving. Agent
  reports are evidence, never approvals. -->

- [ ] Every critical-lens blocker is fixed, or accepted with a reason: <list, or "none">
- [ ] The spec's `what-hash` matches `python scripts/council.py hash <spec>`
- [ ] The `council` CI check is green
- [ ] If the CI log shows `BOOTSTRAP: head council.py used — reviewer must clear`: I read the changes to `scripts/council.py` and the adapter in this PR
- [ ] If this PR changes a workflow or the gate script (`.github/workflows/**`, `scripts/council.py`, an adapter, or `.github/CODEOWNERS`): I read every change to those files in the changed-file list. I do not rely on the `WORKFLOW CHANGED — reviewer must clear` CI line, because this PR can edit the step that prints it
- [ ] Hotfix only: the PR body has an `Incident:` line, and the follow-up spec is due within 24 hours (`docs/HOTFIX.md`)
- [ ] Hotfix without a spec only: the fix has a regression test, or the follow-up spec names one (CI does not check this)

## Tests and verify

- New tests: <n>. Total: <n>.
- Local verify (adapter `[commands]`): lint, format check, tests, build — <results>
- `fix` only: `docs/reviews/<spec-name>-ci-results.txt` has `base: fail` and `head: pass`

## Plan deviations

none | <what changed from the implementation plan, and why>

## Rollback

<!-- How to undo this change. Required for Critical and for breaking changes. -->
