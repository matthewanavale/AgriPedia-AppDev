# Argus (code gate) review — Stop the app lockout and the loss of saved plants — lens: correctness
**Verdict:** PASS
**Reviewer must clear before approving:** no (lens is advisory per adapter)

## Findings
| ID | Severity | Rubric item | Finding (input → failure → who is affected) | Evidence | Suggested fix |
|---|---|---|---|---|---|
| — | — | — | No findings. | — | — |

## Rubric coverage
| Item | Result | What I checked |
|---|---|---|
| K1 Acceptance criteria | Pass | AC1 to AC15 each map to code and to a test in `test/crop_manager_test.dart`, `test/home_page_test.dart` or `test/app_lockout_test.dart`. The D7 note texts match exactly (`lib/widgets/crop_cards.dart`). I did not run the tests, lint, format check or build. |
| K2 Tests can fail | Pass | By reading only. The tests assert loaded IDs, stored strings, layout rectangles, page types and captured log lines. The AC14 tests first require a non-empty log. |
| K3 No weakened tests | Pass | No assertion is removed or skipped. `openHome` in `test/home_page_test.dart` now seeds storage itself. With no damaged entries, the content is the same as before. |
| K4 Edge cases | Pass | Empty string, `null`, number, list, truncated JSON, missing field and wrong type all go to the damaged list (`lib/CropManager.dart:173-181`). Duplicate damaged entries stay. `loadCrops` has no `await` between the two list assignments (`:182-183`), so repeated loads do not add entries. `saveCrops` writes both lists (`:199-202`). For the Welcome page, I traced the intrinsic height (200 dp minimum plus the fixed content) and the 200 to 580 dp limits (`lib/main.dart:99-123`). |
| K5 Error paths | Pass | Each entry decode catches errors and exceptions, keeps the entry and logs a warning. Two log lines now give only the error type (`lib/CropManager.dart:54`, `:109`). The plan requires this. It does make two sensor read failures of the same class look the same in the log. A non-list value at `crops` is excluded by the spec. |
| K6 Boundaries | Pass | The stored format does not change. The delete path (`lib/AnalysisPage.dart:209-210`) saves through the manager, so damaged entries stay. `logCropData` has no caller in `lib/`. `clearCrops` clears both lists. |
| K7 Imports and names | Pass | `dart:math`, `DamagedPlantNote`, `_cardDecoration`, `_textColor` and `damagedCount` exist. The `logger` import was removed from `HomePage.dart` together with its only use. |
| K8 Scope | Pass | Code changes match plan items 1 to 9. The other new files are the spec and its review reports. |
| K9 Type claim | Pass | The three changes correct the three reproduced symptoms. D11 covers the note as the error state of the corrected load. |
| K10 Regression evidence | Pass | `docs/reviews/fix-app-lockout-and-lost-plants-ci-results.txt` has exactly `base: fail` and `head: pass`. |

## Type and scope check
- `fix` is consistent with the diff. The stored crop format and crop advice do not change.
- `lib/load_savecrop.dart` and `lib/Dashboard.dart:177` are unchanged, as the spec and erratum E1 say.

## Outside my lens (no severity)
- `docs/specs/fix-app-lockout-and-lost-plants.md:289` — the status line still says "Stopped at: tests", but steps 4 to 6 are checked.
