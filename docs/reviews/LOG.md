# Council run log

One row per `/convene` or `/audit` run. `/convene` adds the row in the final
commit of the pull request (step 7). Fill "Escaped defects" later, when a
defect from this change is found after the merge. The log is the data for
the review after 20 runs (`docs/COUNCIL.md`, "Cost"): a gate that rarely
finds confirmed issues for a class is cut back by a reviewed PR to the
adapter.

## Format

| Column | What to write |
| --- | --- |
| Date | The date of the PR (`YYYY-MM-DD`) |
| Spec / audit | The spec or audit record path |
| PR | The PR number or URL |
| Type / class | For example `fix` / Normal |
| Command | `/convene`, `/ship`, or `/audit` |
| Atlas rounds | `0` (Lite), `1`, or `2` |
| Atlas findings | blockers / majors / minors in the last round |
| Lenses | The Argus lenses that ran; dropped lenses in brackets |
| Argus findings | blockers / majors / minors, all lenses together |
| Confirmed / false positive | Findings that the human or Atlas confirmed / marked false |
| Fix loops | Argus fix-loop re-runs (`0` or `1`) |
| Tokens per gate | Atlas / Argus / Crew, from the tool, or "not shown" (token use is best effort: some tools do not report it) |
| Time | Wall-clock minutes for the run |
| Rework PRs | Later PRs that fix this change |
| Escaped defects | Defects from this change found after the merge |

## Runs

| Date | Spec / audit | PR | Type / class | Command | Atlas rounds | Atlas findings | Lenses | Argus findings | Confirmed / false positive | Fix loops | Tokens per gate | Time | Rework PRs | Escaped defects |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 2026-12-23 | `docs/specs/feat-any-plant.md` | [2](https://github.com/matthewanavale/AgriPedia-AppDev/pull/2) | `feat` / Critical | `/convene` | 2 | 0 / 3 / 7 | data-safety, correctness, a11y, ux, ui, docs-accuracy | 0 / 3 / 21 | not measured / 0 | 0 (seven advisory fixes, no re-run) | 216k / 821k / 440k | not measured | | |
| 2026-12-24 | `docs/specs/fix-app-lockout-and-lost-plants.md` | [3](https://github.com/matthewanavale/AgriPedia-AppDev/pull/3) | `fix` / Critical | `/convene` | 1 | 0 / 0 / 8 | data-safety, correctness, a11y, ux, ui, docs-accuracy | 0 / 4 / 11 | not measured / 0 | 0 (three advisory fixes, no re-run) | 102k / 264k / 518k | not measured | | |
| 2026-12-24 | `docs/specs/fix-wrong-sensor-advice.md` | [4](https://github.com/matthewanavale/AgriPedia-AppDev/pull/4) | `fix` / Critical | `/convene` | 1 | 0 / 0 / 4 | correctness, a11y, ux, ui, docs-accuracy | 0 / 0 / 5 | not measured / 0 | 0 (two advisory fixes, no re-run) | 99k / 180k / 324k | not measured | | |
