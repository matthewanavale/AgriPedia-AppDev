# Argus (code gate) review — Correct the advice for missing readings, decimals, and light — lens: a11y

No visual check: static review only.

**Verdict:** PASS_WITH_ADVISORIES
**Reviewer must clear before approving:** no (lens is advisory per adapter)

## Findings
| ID | Severity | Rubric item | Finding (input → failure → who is affected) | Evidence | Suggested fix |
|---|---|---|---|---|---|
| G-A11Y-1 | minor | W12 Status messages (4.1.3) | A sensor reading arrives while the Home page is open. A card changes from "Temperature: No reading yet" to the usual advice. The card is not a live region, so a screen reader does not announce the change. A screen reader user must move to the card again to learn that the reading arrived. The same happens in reverse when a later reading lacks a value. Cards already changed silently before this diff, so this is not a regression. | `lib/widgets/crop_cards.dart:139-140` (`Semantics(container: true)`, no `liveRegion`); `lib/HomePage.dart:310-338`; AC7 test in `test/sensor_advice_test.dart` checks the visible text only | Follow up outside this fix. Announce a change from missing to available once. Do not set `liveRegion` on all cards, because four cards per plant that update often would be noisy. |

## Rubric coverage
| Item | Result | What I checked |
|---|---|---|
| W1 Text contrast | Pass (from code) | The new card text uses the existing `_textColor` (38,50,56) on white (`crop_cards.dart:5,8,72-77`). The calculated ratio is about 13:1. |
| W2 Non-text contrast | Pass (from code) | The question mark icon uses the same color on white (`crop_cards.dart:66,82`). |
| W3 Keyboard | N/A | The diff adds no action or control. |
| W4 Focus visible | N/A | The diff adds no focusable element. |
| W5 Focus not obscured | N/A | The diff adds no sticky part or dialog. |
| W6 Target size | N/A | The diff adds no pointer target. |
| W7 Dragging | N/A | The diff adds no drag action. |
| W8 Accessible authentication | N/A | The app has no login. |
| W9 Redundant entry | N/A | The diff adds no input. |
| W10 Labels | N/A | The diff adds no form control. |
| W11 Name, role, value | Pass | `_noReadingCard` reuses `CropTaskCard`, which is one semantics container (`crop_cards.dart:139-140`). The AC9 test expects the label to be the plant name, the status line, and the task line. I did not run it. |
| W12 Status messages | Finding | G-A11Y-1. |
| W13 Resize and reflow | Pass (from code) | The status and task text sit in `Flexible` inside `Expanded`, so they wrap (`crop_cards.dart:69-78,149`). The card has a minimum height and no fixed height. The AC9 tests check 360x640 at text scale 1 and 2. I did not run them or see a screen. No test covers 320 dp. |
| W14 Color alone | Pass | The missing state is shown in words and with a different icon shape. It does not use color (`lib/HomePage.dart:302-308`). |
| W15 Text alternatives | Pass | The leaf and question mark icons have no semantic label. The text next to them gives the full meaning, so they act as decorative. |

## Type and scope check
- `CI_RESULTS` has exactly `base: fail` and `head: pass`.
- The UI changes are within scope: three task cards for a missing reading, and the light band text. The layout for a valid reading does not change.
- D4 holds in the code. Each missing card names its measurement, so a screen reader user can tell the cards apart.

## Outside my lens (no severity)
- None.
