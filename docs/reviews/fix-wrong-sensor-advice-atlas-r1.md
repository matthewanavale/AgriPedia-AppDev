# Atlas (spec gate) review — Correct the advice for missing readings, decimals, and light (round 1)
**Verdict:** READY
**Type / class:** claimed fix/Critical → confirmed fix/Critical (`lib/FuzzyLogic.dart` is in `ask_first`; the change corrects wrong output and adds no stored data or capability)
**One-line reason:** The root causes are proven at the cited lines, the criteria are testable, and only minor gaps remain.

I had read and search tools only. I did not run the tests or lint. Test results come from the repro report.

## Findings
| ID | Severity | Check | Finding | Evidence | Kind | Closing condition / options |
|---|---|---|---|---|---|---|
| A1 | minor | Goals are clear | D4 says "the first line of the task card" names the measurement. The first line of the card is the plant name. The status is the second line. A literal reading would replace the plant name. | Spec D4; `lib/widgets/crop_cards.dart:153-159` | single | D4 names the status line, and says that the plant name stays. |
| A2 | minor | Goals are testable | D7 has two parts: the alert check skips a missing reading, and no alert starts to fire. AC8 can prove only the second. No status text contains "High" or "Low" with a capital letter, so AC8 passes with or without the skip. The third pull request will make alerts work and will rely on the skip. | Spec D7, AC8; `lib/HomePage.dart:51,56,66,71,81,86`; `lib/FuzzyLogic.dart:74-126` | choice | (a) State that AC8 is a guard only, and that the skip is checked by code review. No extra code, but the skip has no test. (b) Require the alert check and the cards to use the same tested text-to-number rule. The parse is tested, the skip itself is not. (c) Move the skip to the alerts pull request. Smaller change, but the known defect stays at `:48`, `:63`, `:78` until then. |
| A3 | minor | Risks are named | A live reading that lacks one key stores `'N/A'` over the earlier valid value. The card then changes from advice to "No reading yet" and "Check that the sensor is on.", although the sensor is on and had sent a value. The risk table covers only a new plant. The words are the owner's decision (D1). Only the unnamed case is the finding. | `lib/CropManager.dart:94-105`; spec "Risks & edge cases" | single | The risk table names this case and its accepted result. |
| A4 | minor | Goals are clear | The lint limit is "the 93 messages of today". No file in `docs/` records this number. The project rules and the adapter say about 150. The repro report ran lint on one file only. | Spec acceptance criteria; `aidlc.toml:54`; `docs/reviews/fix-wrong-sensor-advice-repro.md:54` | single | The spec gives the command and commit that produced 93, or states the limit as "no more than the base commit". |

## Checklist
| # | Item | Result | What I checked |
|---|---|---|---|
| 1 | Fits the codebase | Pass | `CropTaskCard` already accepts `statusLabel` and `statusIcon` (`crop_cards.dart:122-136`). The D1 words and the D5 icon exist in `SoilResult.noReading` (`FuzzyLogic.dart:26-30`). D2 agrees with `soilPercent`, which uses `double.tryParse`, `isFinite`, and `round()` (`:47-52`). |
| 2 | Goals are clear | Pass, with A1, A2, A4 | "Valid reading" and "Missing reading" are defined with examples. AC1 to AC7 and AC9 give exact inputs and results. The rounded values agree with the band limits in `FuzzyLogic.dart:64-140`. |
| 3 | Scope is bounded | Pass | In and out of scope are explicit. Soil advice, Dashboard, date order, and stored format are excluded. No criterion exceeds the scope. |
| 4 | Risks are named | Pass, with A3 | Rollback is a revert with no data change. This is correct, because the fix changes only how stored text is read. False zeros are accepted (D8). The effect of decimals on users is stated. |
| 5 | Plan is buildable | Pass | The two code files, two test files, and required fakes exist. `MyHomePage` accepts `weatherCard` and `notify` (`HomePage.dart:17-21`). The file-level plan is step 3 in the v3 template, so its absence now is correct. |
| fix | Root cause proven: S1, S2 | Pass | `int.tryParse(...) ?? 0` is at `HomePage.dart:298`, `:307`, `:316`. The report has failing tests for `''`, `'N/A'`, and decimals. The real-0 controls show the same advice. |
| fix | Root cause proven: S3 | Pass | One branch ends at 200 and the next starts at 280 (`FuzzyLogic.dart:88-90`, `:102-104`). Values between them reach the final `else`. Tests at 201, 240, and 279 fail. Controls at 200 and 280 pass. |
| fix | Other call sites | Pass | A search of `lib/*.dart` and `lib/services` finds `int.tryParse` only at the six cited lines. The temperature and humidity bands have no gap. |
| fix | Blast radius | Pass | In `lib/`, only `HomePage.dart` calls the six functions. `crop_cards.dart` uses only the soil result. |
| fix | Right layer, right type | Pass | The parse and the bands are the cause, and both are corrected there. No schema change. The missing-reading card reuses an existing state. |
| class | Surfaces | Pass | `HomePage.dart` matches `app` and `ui`. `FuzzyLogic.dart` matches `app`. The spec and reports match `docs`. The `data` surface is not touched. |
| tests | Repro count | Pass | The file has 13 symptom tests (6 + 4 + 3) and 7 controls, as the spec says. |

## Not mentioned by the spec but affected
- `test/home_page_test.dart:130` — expects exactly three "Status: " lines. It uses valid readings, so it should still pass (D6). It will catch an accidental label change.
- `test/fuzzy_logic_test.dart` — has no light tests today, and checks only status texts for temperature and humidity. The AC6 tests are therefore the first guard on the light limits.
- `lib/widgets/crop_cards.dart` — no change appears necessary, because the card already supports the new label and icon.
