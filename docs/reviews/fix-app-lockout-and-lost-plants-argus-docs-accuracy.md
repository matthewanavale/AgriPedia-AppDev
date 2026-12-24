# Argus (code gate) review — Stop the app lockout and the loss of saved plants — lens: docs-accuracy
**Verdict:** PASS_WITH_ADVISORIES
**Reviewer must clear before approving:** no (lens is advisory per adapter)

No visual check: static review only. I did not run tests or commands.

## Findings
| ID | Severity | Rubric item | Finding (input → failure → who is affected) | Evidence | Suggested fix |
|---|---|---|---|---|---|
| G-DOC-1 | minor | R6 No stale status | The status block ticks "5 implement" and "6 verify", but still says "Stopped at: tests (the tests checkpoint for Critical)". A person who resumes or reviews the run reads the wrong state. | `docs/specs/fix-app-lockout-and-lost-plants.md:284-289` | Set "Stopped at" to "—" or to the current step. This block is outside `what-hash`. |
| G-DOC-2 | minor | R4 Matches the code | "Rollout and rollback" says that an older version "reads the good entries as before". The next sentences say that, with a damaged entry in the list, it shows no plants. The base code confirms the second statement, because one `map(...).toList()` fails on the first bad entry. The first sentence can mislead the person who decides on a rollback. | `docs/specs/fix-app-lockout-and-lost-plants.md:186-188`; removed line `cropsData.map((json) => CropData.fromJson(json))` in `lib/CropManager.dart` | Write: "With no damaged entry, an older version reads the plants as before." This section is inside `what-hash`, so it needs an erratum. |
| G-DOC-3 | minor | R4 Matches the code | "Reproduction" says that `test/app_lockout_test.dart` "has 9 tests". The file in this branch has 16 test cases, because AC10 to AC13 added 7. A reviewer who counts them finds a mismatch. | `docs/specs/fix-app-lockout-and-lost-plants.md:84-85`; `test/app_lockout_test.dart:33,79,99,120,158,170,196,239,248,263` (with loops) | Write "had 9 reproduction tests at commit `61d4652`". This needs an erratum. The reviewer can also accept it as a historical statement. |

## Rubric coverage
| Item | Result | What I checked |
|---|---|---|
| R1 Commands exist | Pass | `flutter test test/app_lockout_test.dart` in the repro report names a file that exists. The changed docs add no other command to run. |
| R2 Paths exist | Pass | The spec, repro, Atlas and triage paths exist under `docs/`. The cited source and test files are in the repo or the diff. |
| R3 Links resolve | Pass | The changed docs add no relative Markdown link. I did not run `council.py links`. |
| R4 Matches the code | Findings G-DOC-2, G-DOC-3 | These match the code: the D7 note words, the 200 to 580 dp picture, 24 dp plus the bottom inset, 14 pt note text, `liveRegion`, removal of `logCropData`, the log contents (D14), the single `loadCrops` caller, no `clearCrops` caller, and no import of `load_savecrop.dart` or `test.dart`. The removed debt entry matches the removed "test" tab. The two Weather card debt entries are still listed. |
| R5 One source | Pass | The diff changes no rule that a second file holds. `README.md` makes no claim about tabs, the Welcome page, or stored plants. |
| R6 No stale status | Finding G-DOC-1 | Spec status block and frontmatter. The unticked 6a, 7 and 8 rows match the current state. |
| R7 Writing standard | Pass | Spec decisions, design and UI-GUIDELINES edit. Sentences are short and terms are defined. |
| R8 Placeholders | Pass | `<lenses>`, `<lens>` and `<url>` are only in unticked status rows that later steps fill. |

## Type and scope check
- The doc changes are in scope. The UI-GUIDELINES edit is the one that the spec's Scope section names.
- `CI_RESULTS` has exactly `base: fail` and `head: pass`.

## Outside my lens (no severity)
- None.
