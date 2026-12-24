# Argus (code gate) review — Correct the advice for missing readings, decimals, and light — lens: docs-accuracy
**Verdict:** PASS_WITH_ADVISORIES
**Reviewer must clear before approving:** no (lens is advisory per adapter)

No visual check: static review only. I ran no commands.

## Findings
| ID | Severity | Rubric item | Finding (input → failure → who is affected) | Evidence | Suggested fix |
|---|---|---|---|---|---|
| G-DOC-1 | minor | R4 Matches the code | The spec says the screen reader part of AC9 "can pass before the fix" and is a guard. The test compares each card label to the full "No reading yet" lines. Before the fix, the cards show the advice for 0, so the test fails. The count of 46 new failing tests in the status section agrees with this. A reviewer who reads the plan gets a wrong view of which tests are guards. | `docs/specs/fix-wrong-sensor-advice.md:207-208`; `test/sensor_advice_test.dart` (test "AC9: a screen reader reads...", expects `lines.join('\n')`) | Delete "and the screen reader part of AC9". This line is in the implementation plan, outside the what-hash range. |
| G-DOC-2 | minor | R6 No stale status | The spec says `test/sensor_advice_test.dart` "has 20 tests". The file now has 49: the 20 reproduction and control tests, plus 29 AC tests. A reader who runs the file sees a different count. | `docs/specs/fix-wrong-sensor-advice.md:71-73`; `test/sensor_advice_test.dart` | This line is in the hashed WHAT range, so an edit needs a new approval. Do not edit it only for this. Give the current count in the PR body. |

## Rubric coverage
| Item | Result | What I checked |
|---|---|---|
| R1 Commands exist | Pass | `flutter test`, `flutter analyze --no-fatal-infos --no-fatal-warnings`, `tests/council.sh` and `/convene resume <branch>` agree with `CLAUDE.md` and `aidlc.toml`. I did not run them. |
| R2 Paths exist | Pass | The changed docs name the source, test, report, rubric and agent files. I found them in the repo. The `-argus-<lens>.md` reports are marked pending, and this gate creates them. |
| R3 Links resolve | Pass | I saw no relative Markdown links in the changed docs. I did not run `council.py links`. |
| R4 Matches the code | Finding G-DOC-1 | These agree with the code: the `wholeReading` rule, rounding as in `soilPercent`, the light limits (150, below 280, 350, 450), the card words and icon, one shared private card function, the alert skip, and the alerts that cannot fire today ("High"/"Low" against lower-case statuses). Also `lib/CropFormPage.dart:118-120`, and only `HomePage.dart` calls the six functions. The counts 13 + 7, and 46 failing new tests with 243 in total, are consistent with the test files. I did not check the lint count of 93. |
| R5 One source | Pass | No rule file changed. The spec, triage and Atlas report agree on the four findings and their fixes. |
| R6 No stale status | Finding G-DOC-2 | The Council status shows 6a, 7 and 8 as pending, which is correct now. |
| R7 Writing standard | Pass | The spec uses short sentences, active voice and defined terms. |
| R8 Placeholders | Pass | The only placeholder is `<lens>` in the pending 6a line, which is intended. |

## Type and scope check
- `CI_RESULTS` has exactly `base: fail` and `head: pass`.
- The type `fix` agrees with what the docs describe. The changed files in the diff are within the spec scope, with the spec and its reports added.

## Outside my lens (no severity)
- None.

Report template: `/home/user/AgriPedia-AppDev/docs/reviews/_ARGUS-TEMPLATE.md`. Spec: `/home/user/AgriPedia-AppDev/docs/specs/fix-wrong-sensor-advice.md`.
