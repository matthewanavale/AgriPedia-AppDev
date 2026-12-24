# Argus (code gate) review — Correct the advice for missing readings, decimals, and light — lens: correctness
**Verdict:** PASS_WITH_ADVISORIES
**Reviewer must clear before approving:** no (lens is advisory per adapter)

No visual check: static review only. I did not run tests, lint, format check or build.

## Findings
| ID | Severity | Rubric item | Finding (input → failure → who is affected) | Evidence | Suggested fix |
|---|---|---|---|---|---|
| G-COR-1 | minor | K2 Tests can fail | No widget test requires the advice for a decimal reading. The four "symptom 2" tests only require that the advice for 0 is absent. If a task card parsed with `int.tryParse` and kept the new null branch, `25.5` would show "Temperature: No reading yet". By reading the tests, all of them would still pass: the AC1 and AC2 inputs are not decimals, AC3 to AC6 do not go through `HomePage`, and AC7 sends whole numbers. The code is correct today. A later regression would reach users whose sensor sends decimals. | `test/sensor_advice_test.dart:88-112`, `:245-251`; `lib/HomePage.dart:311-312`, `:321-322`, `:331-332` | In the live decimal test, also expect the card lines for the rounded values (temperature 26, humidity 61, light 301). |

## Rubric coverage
| Item | Result | What I checked |
|---|---|---|
| K1 Acceptance criteria | Pass | AC1: `wholeReading` returns null for the seven texts, and widget tests check the exact lines and icon. AC2 and AC7: exact card lines. AC3 to AC6: unit tests match the bands in `lib/FuzzyLogic.dart:93-148`. AC8: present as the guard that the spec describes. AC9: layout at both text scales and semantics label. The lint count, build and format criteria are not verified. |
| K2 Tests can fail | Finding G-COR-1 | AC tests assert exact words. AC8 cannot detect removal of the D7 skip, because no status contains "High" or "Low". The spec states this limit, so it is not a finding. |
| K3 No weakened tests | Pass | `test/fuzzy_logic_test.dart` only gains lines. `test/sensor_advice_test.dart` is new against the base and has the 13 symptom tests and 7 controls. I did not compare it with the repro commit. |
| K4 Edge cases | Pass | Empty, `N/A`, `null`, NaN, Infinity and text give null. `26.5` gives 27, `-1.5` gives -2, `0` stays valid. A live reading without a key stores `N/A` (`lib/CropManager.dart:94-97`) and shows the missing card, as the risk table accepts. |
| K5 Error paths | Pass | The diff adds no external call. `double.tryParse` failure is handled. Non-finite values are rejected before `round()`. |
| K6 Boundaries | Pass | Searched `lib/` for the six advice functions and the reading fields. Only `HomePage.dart` calls them. All six parse sites use `wholeReading`. Light bands now have no gap: 150, 151 to 279, 280 to 350, 351 to 450, 451 and above. |
| K7 Imports and names | Pass | `SoilResult.noReading` label, advice and icon exist. `CropTaskCard` accepts `statusLabel` and `statusIcon`. The test helpers exist in `test/support/fakes.dart`. |
| K8 Scope | Pass | Code changes are limited to the two planned files and two test files. The other files are the spec and Council reports. No other limit or word changed. |
| K9 Type claim | Pass | The change corrects wrong output. It adds no stored data or capability. `fix` is accurate. |
| K10 Regression evidence | Pass | `docs/reviews/fix-wrong-sensor-advice-ci-results.txt` has exactly `base: fail` and `head: pass`. |

## Type and scope check
- `fix` / Critical agrees with the diff. `lib/FuzzyLogic.dart` is on the `ask_first` list.
- No change to the stored format, Firebase paths, soil advice or Dashboard.

## Outside my lens (no severity)
- None.
