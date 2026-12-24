# Atlas (spec gate) review — Stop the app lockout and the loss of saved plants (round 1)

**Verdict:** READY
**Type / class:** claimed fix/Critical → confirmed fix/Critical. Question 7 ("correct behavior that was never intended") is the first "yes" for all three symptoms. `lib/CropManager.dart` is an `ask_first` path and is on the critical `data` surface.
**One-line reason:** I confirmed all three root causes in the code, and the scope and rollback are sound. Only minor gaps remain.

I read the code and the repro report. I did not run the tests.

## Findings
| ID | Severity | Check | Finding | Evidence | Kind | Closing condition / options |
|---|---|---|---|---|---|---|
| A1 | minor | Risks / goals | The log mitigation has no acceptance criterion, and the current code does the opposite. `loadCrops` logs the full raw list. `saveCrops` logs the full list that it writes, which will now include damaged entries. The text of a `FormatException` can also include the source text. A builder who reads only the criteria can miss this. | `lib/CropManager.dart:163`, `:179`; spec "The app logs only the count of damaged entries and the error type" | single | The spec makes the log rule a checkable item, and says that it covers both existing log lines. |
| A2 | minor | Goals | "Each damaged entry one time" is ambiguous when two damaged entries have the same text. A builder could remove duplicates by text. That deletes a stored entry and conflicts with D1. | Spec AC2 "one time, with the same text"; AC3 "storage has no copies"; D1 | single | The spec says that saves and loads keep the number of damaged entries, also for entries with equal text. |
| A3 | minor | Goals | With only damaged entries, the Home page also shows "No Crops Found. Please Add a Crop First." and "No Tasks Available". The spec does not say if these texts stay below the note. | `lib/HomePage.dart:188-204`, `:240-256`; AC4 | choice | (a) Keep both texts: smallest change, but the messages partly conflict. (b) Change the empty text when damaged entries exist: clearer, but more scope and new words. |
| A4 | minor | Goals | Picture behavior is defined at only three sizes. No minimum height is given for large text or for 640x360 dp. "Small phone" is not defined. | D10 "smaller on a small phone"; AC10–AC12 | single | The spec gives a sizing rule, for example "use the free height, up to 580 dp, but not less than N". |
| A5 | minor | fix: root cause | S3 gives a file but no line. The cause is correct: three pages, four items, and an index with no check. | Spec "S3. `lib/NavigationBar.dart` gives three pages"; `lib/NavigationBar.dart:30-34`, `:47`, `:73-76` | single | The S3 cause cites these lines. |
| A6 | minor | Goals / test plan | AC13 says that each tab "opens its page". The existing S3 test checks only that there is no exception. It would pass if a tap opened the wrong page. | `test/app_lockout_test.dart:172-185`; AC13 | single | The test plan says that the tab test checks the page type for each tab. |
| A7 | minor | Risks (accessibility) | The note appears after an async load. The project checklist asks that status changes are announced. AC9 covers only reading the note as one unit. Similar messages in the app use `liveRegion`. | `docs/UI-GUIDELINES.md:61`; `lib/AddCrop.dart:157-159` | choice | (a) Announce the note: follows the checklist, but it can repeat each time that Home opens. (b) Do not announce it, and record the reason: quieter, but a deviation. |
| A8 | minor | Type | D11 cites `docs/UI-GUIDELINES.md` for the type. That file supports the need for an error state, but it does not define types. The type rules are in the convene skill, which also says that a fix that needs new behavior becomes a `feat`. I accept `fix`: the note reports the failure that the corrected load now handles. | Spec D11; `docs/UI-GUIDELINES.md:37-39`; `.claude/skills/convene/SKILL.md:120-126` | single | D11 cites the type rule, and keeps the guideline as the reason for the note. |

## Checklist
| # | Item | Result | What I checked |
|---|---|---|---|
| 1 | Fits the codebase | Pass | Every cited line matches. All app saves go through `CropDataManager.saveCrops`, including the second save after a delete (`lib/AnalysisPage.dart:209-210`). The bar does use its fixed style with three items, because no `type` is set. |
| 2 | Goals are clear | Pass, with minors | The criteria are testable. The note text is exact for one and two entries. See A1–A4 and A6. |
| 3 | Scope is bounded | Pass | In-scope and out-of-scope lists are explicit. A search found no caller of `lib/load_savecrop.dart` in `lib/`. The debt entry exists at `docs/UI-GUIDELINES.md:97-98`. |
| 4 | Risks are named | Pass, with minors | Rollback is present, and it honestly says that the old version still loses data. `Error` and `Exception` are both covered. See A1 and A7. |
| 5 | Plan is buildable | Pass | Files and test files are concrete. The needed fakes exist in `test/support/fakes.dart`. The work is not split in parallel, so it needs no shared contracts. |
| fix | Root cause proven | Pass | S1: fixed 580 dp picture in a `Column` with no scroll (`lib/main.dart:98-100`). S2 load: one `map(...).toList()` (`lib/CropManager.dart:162`), which matches the repro stack trace. S2 loss: the save writes only `cropList` (`lib/CropManager.dart:175-178`). S3: see A5. The repro report shows 9 failing tests, in two runs. |
| fix | Other call sites | Pass | `lib/load_savecrop.dart:16` has the same defect. The spec names it and leaves it out because it is unused. |
| fix | Right layer | Pass | The load and save in the manager are the correct place. All add, edit, delete, and sensor paths meet there. |
| fix | New behavior or schema | Pass | The stored format does not change. For the note, see A8. |
| — | Human decisions | Pass | The `[you]` decisions D1–D4 and D8 are written down and consistent with the scope and criteria. The permanent note is stated openly in D8. |

## Not mentioned by the spec but affected
- `lib/CropManager.dart:163`, `:179` — log lines that print stored text (A1).
- `lib/HomePage.dart:188-204`, `:240-256` — empty-state texts that show together with the note (A3).
- `lib/AnalysisPage.dart:68-86` — with only damaged entries, this page shows its normal empty text and no note. This is consistent with D2, which puts the note on Home only.
