# Argus (code gate) review — Stop the app lockout and the loss of saved plants — lens: ui

No visual check: static review only.

**Verdict:** PASS_WITH_ADVISORIES
**Reviewer must clear before approving:** no (lens is advisory per adapter)

## Findings
| ID | Severity | Rubric item | Finding (input → failure → who is affected) | Evidence | Suggested fix |
|---|---|---|---|---|---|
| G-UI-1 | minor | C7 / C1 | The SVG is 360x511, and its art bleeds off both sides (full-width image rect, ground paths from x=-7 to 415). On a 360x640 dp phone the picture box is about 385 dp high, so the art scales to about 271 dp wide, with about 45 dp of gradient on each side. flutter_svg clips to the viewBox by default, so ground and clouds should end in hard vertical edges mid-screen. Before, the art filled the 360 dp width. Users of short phones see an inset picture. I inferred this from the code and did not see it rendered. | `lib/main.dart:115-119`; `assets/bg-welcome.svg:1-4,30`; `flutter_svg-2.0.9/lib/svg.dart:82,499` | Check on a 360x640 phone. If the edges show, fill the width and crop the sky (`fit: BoxFit.cover` with a bottom alignment), then check that the person and plants are not cut. |
| G-UI-2 | minor | C5 | With large text (for example x2 at 360 dp), "Monitoring Crop Growth" wraps. It has no `textAlign` or side padding, so its lines align left and can touch the edges, while the body text below is centred. The missing alignment is older, but this change makes the large-text layout usable and re-lays this block. | `lib/main.dart:124-132`, compare `lib/main.dart:140-142` | Add `textAlign: TextAlign.center` and a small horizontal padding. |

## Rubric coverage
| Item | Result | What I checked |
|---|---|---|
| C1 Existing components | Pass (see G-UI-1) | The note reuses `_cardDecoration()`, `_textColor`, Inter, and 15 dp padding (`lib/widgets/crop_cards.dart:181-200`). It uses `_fitWidth` like the other cards. The plan names the analog. |
| C2 Spacing and grouping | Pass | The note is a separate card with the same 15 dp gap as the other sections (`lib/HomePage.dart:157-161`). Icon and text have a 10 dp gap, as in the task cards. |
| C3 Navigation | Pass | No new view. The dead "test" item is gone, and three tabs match three pages (`lib/NavigationBar.dart:30-34,52-73`). |
| C4 Wayfinding | Pass | No new deep view. All tab labels now show in the fixed bar style. |
| C5 Hierarchy | Minor | The note is first on Home, with an icon and plain text. See G-UI-2 for the Welcome heading. |
| C6 Primary action | Pass | The note adds no button. "Add Crop" and "Continue" keep their styles. No destructive action is added. |
| C7 Responsive | Minor | The note text is in `Expanded` and wraps. The Welcome page scrolls vertically only. The 293 dp body width comes from padding and is safe at 360 dp and up. See G-UI-1. |
| C8 Deviations | Pass | I found no deviation from the guidelines that needs a reason. The debt entry for the "test" tab is correctly removed. |

## Type and scope check
- `CI_RESULTS` reads exactly `base: fail` and `head: pass`.
- The UI changes match the spec: the note, the `MyWelcomePage` layout, and the tab removal. Welcome words, colours and spacing are unchanged, apart from the planned bottom space.
- I saw no UI change outside the scope.

## Outside my lens (no severity)
- `lib/NavigationBar.dart:82` — the unselected label colour (175,183,187) on white is about 2:1 contrast, and these labels now always show.
