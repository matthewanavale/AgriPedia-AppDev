# Argus (code gate) review — Stop the app lockout and the loss of saved plants — lens: data-safety

**Verdict:** PASS_WITH_ADVISORIES
**Reviewer must clear before approving:** no (lens is critical, but there are no blockers or majors)

I read the code and the diff. I did not run the tests.

## Findings
| ID | Severity | Rubric item | Finding (input → failure → who is affected) | Evidence | Suggested fix |
|---|---|---|---|---|---|
| G-DS-1 | minor | D2 Data loss | One path to the S2 loss remains, and it is older than this change. If the first `SharedPreferences.getInstance()` fails, `loadCrops` throws before it sets either list. `damagedCount` stays 0, so no note shows. The library permits a retry after a failure. If the user then adds a plant and the retry succeeds, `saveCrops` writes only the new plant over all stored entries, good and damaged. A failed platform read is rare, and the spec does not name this risk. A value at `crops` that is not a string list has the same effect, but the spec accepts that case. | `lib/CropManager.dart:168-169`, `:197-203`; `lib/HomePage.dart:122-126` (no error handling); `shared_preferences-2.2.3/lib/shared_preferences.dart:80-87` | Follow-up: do not save until one load has completed, or load again before the first save. Test it with a store that fails one time. |
| G-DS-2 | minor | D2 Data loss (deletion does not hold) | `clearCrops` waits for `prefs.clear()` before it empties the two memory lists. If a sensor reading arrives during that wait, `saveCrops` writes the old good and damaged entries back to storage. The cleared plants return at the next load. `clearCrops` has no caller in `lib/`, so no user is affected today. The AC6 test covers only a save after the clear is complete. | `lib/CropManager.dart:207-212`; `test/crop_manager_test.dart`, AC6 | Empty both lists and call `_syncConnections()` before `await prefs.clear()`. |

## Rubric coverage
| Item | Result | What I checked |
|---|---|---|
| D1 New migration only | N/A | There is no database or migration. `lib/CropData.dart` is not in the diff, so the stored JSON format is the same. |
| D2 Data loss | Pass, with G-DS-1 and G-DS-2 | All live writes to `crops` use `saveCrops`: add, edit, delete, sensor reading, `lib/Dashboard.dart:168`, and the second save at `lib/AnalysisPage.dart:210`. Each save writes the good entries, then the damaged text unchanged. Entries with equal text are not merged. `lib/load_savecrop.dart` also writes the key, but I found no caller, as the spec says. |
| D2 Load and save order | Pass | The good and damaged lists are set with no `await` between them (`lib/CropManager.dart:182-183`). `saveCrops` builds its list and updates the preference cache in one step. A load that follows a save reads the new list. |
| D3 Live data | N/A | The data is a small list on one phone. |
| D4 Rollback | Pass | The format does not change, so an older version can read the good entries. The spec correctly warns that an older version still has the S2 bug and removes plants at its next save. |
| D5 Reverted migration | N/A | This is not a revert. |
| D6 Parameterized queries | N/A | There are no queries. The diff does not change a Firebase path. |
| D7 Defaults and nulls | Pass | A missing or unknown `soilNeed` loads as `damp` (`lib/FuzzyLogic.dart:18-21`). Other missing or wrong-type fields throw, and the per-entry `catch` keeps the text. An untyped `catch (e)` catches both exceptions and errors. AC1 tests eight kinds of damage. AC5 tests the old format. |
| D8 Backfill | Pass | There is no backfill. The rewrite on save is repeatable: each load replaces both lists and does not append. AC3 tests repeated and simultaneous loads. |
| D9 Personal data | Pass | No new personal data is collected. Log lines in `lib/CropManager.dart` hold only counts, sensor IDs, and error types. The log line in `lib/HomePage.dart` is gone. AC14 tests this. Damaged text stays until `clearCrops` runs or the app data is removed. D1, D2, and D8 record that human decision. |

## Type and scope check
- `CI_RESULTS` has exactly `base: fail` and `head: pass`.
- The type `fix` is correct in this lens. The change corrects the load and the save, and adds no schema or format.
- The data changes match the plan: per-entry load, combined save, clear, and log lines. The removed `logCropData` is in the plan, and no reference to it remains in `lib/`.
- The AC2 test covers an add, an edit, a delete, and a reading. It then loads the data with a new manager.
- I found no data change outside the spec's scope.

## Outside my lens (no severity)
- `lib/Dashboard.dart:177` — logs the full stored plant. Erratum E1 leaves this line for the Dashboard phase.
