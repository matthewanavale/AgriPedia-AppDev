No visual check: static review only

# Argus (code gate) review — Correct the advice for missing readings, decimals, and light — lens: ui
**Verdict:** PASS
**Reviewer must clear before approving:** no (lens is advisory per adapter)

## Findings
| ID | Severity | Rubric item | Finding (input → failure → who is affected) | Evidence | Suggested fix |
|---|---|---|---|---|---|
| — | — | — | No findings in the ui lens. | — | — |

## Rubric coverage
| Item | Result | What I checked |
|---|---|---|
| C1 Existing components | Pass | `_noReadingCard` (`lib/HomePage.dart:301-308`) uses the existing `CropTaskCard` and takes the words and icon from `SoilResult.noReading`, the same source as `getTaskSoil` (`:340-349`). It adds no style, color or spacing. The plan names the soil card as the analog. `lib/widgets/crop_cards.dart` is not in the diff. |
| C2 Spacing and grouping | Pass | The missing-reading cards sit in the same column slots, with the same 10 dp gaps (`lib/HomePage.dart:281-292`). The grouping does not change. |
| C3 Navigation | Not applicable | The change adds no view or nav entry. The cards are on Home. |
| C4 Wayfinding | Not applicable | The change adds no deep view. |
| C5 Hierarchy | Pass | Each card keeps the order of plant name, status line, task line (`lib/widgets/crop_cards.dart:153-160`). The labels "Temperature", "Humidity" and "Light" name the missing measurement, as "Soil" does. |
| C6 Primary action | Pass | The change adds no action. "Add Crop" is unchanged (`lib/HomePage.dart:351-375`). |
| C7 Responsive | Pass (static only) | The status text is in a `Flexible`, so it can wrap (`lib/widgets/crop_cards.dart:69-79`). The card body is `Expanded`, and the task list scrolls vertically (`lib/HomePage.dart:275-297`). The AC9 test covers 360x640 at text scale 1 and 2, with overflow, cut-text and card-edge checks. I read that test but did not run it. |
| C8 Deviations | Pass | The plan lists the checklist items that apply and no deviation. I found no new deviation. Item 5 is met by icon plus text, as on the soil card. Item 9 has the empty state "No reading yet" with a next step. |

## Type and scope check
- `CI_RESULTS`, as added in the diff, has exactly `base: fail` and `head: pass`. I did not run any tests.
- The visible changes match the spec scope: three missing-reading cards, the rounded advice and the light band from 201 to 279.
- For a valid reading, the card layout and the "Status" label do not change (D6).

## Outside my lens (no severity)
- None.
