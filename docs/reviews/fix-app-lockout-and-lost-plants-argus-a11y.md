No visual check: static review only

# Argus (code gate) review — Stop the app lockout and the loss of saved plants — lens: a11y
**Verdict:** PASS_WITH_ADVISORIES
**Reviewer must clear before approving:** no (lens is advisory)

## Findings
| ID | Severity | Rubric item | Finding (input → failure → who is affected) | Evidence | Suggested fix |
|---|---|---|---|---|---|
| G-A11Y-1 | major | W1 (1.4.3) | New in this diff. On a 360x640 dp phone at text scale 2, the picture shrinks to 200 dp. The white title then starts at about y=200, over the light middle of the gradient, instead of below a 580 dp picture on dark green. I estimate the first line at about 2.1 to 2.8:1; large text needs 3:1. Text scrolled toward the top also passes over light areas. Low-vision users who use large text are affected. The colours are estimated by eye from the PNG, not sampled, and no screen was seen. | `lib/main.dart:108-132`, `assets/bg-gradient.png` | Put a dark backing behind the text block, or move the dark part of the gradient with the text. |
| G-A11Y-2 | major | W1 (1.4.3), W2 (1.4.11) | Newly exposed by this diff. With four items the bar used the shifting style, which hides unselected labels. With three items it uses the fixed style, which shows them. Two 12 pt labels are now drawn in rgb(175,183,187) on white, about 2.0:1. The unselected Home icon (`#B3BBBF`, already visible before) is also below 3:1. Low-vision users and users in sunlight cannot read the tabs well. | `lib/NavigationBar.dart:49-95` (colour at `:82`), `assets/Home-grey.svg`; Flutter `bottom_navigation_bar.dart:845`, `:853-857` | Use a darker `unselectedItemColor`, for example `#455A64` (already in the other two grey icons), and recolour the Home icon. The spec keeps the colours, so the owner decides. |
| G-A11Y-3 | major | W1 (1.4.3) | Older defect, not caused by this diff; the lines are only re-indented. White 16 pt "Continue" on rgb(247,179,24) is about 1.8:1. It is the only action on the page. It now matters more, because small-phone users can reach the button. The spec puts the Welcome colours out of scope. | `lib/main.dart:157-167` | Use dark text on the orange button. This can be a follow-up. |

## Rubric coverage
| Item | Result | What I checked |
|---|---|---|
| W1 | Fail | G-A11Y-1 to 3. The note text rgb(38,50,56) on white passes. At text scale 1 on 360x640, the Welcome text moves to the darker part of the gradient (estimate). |
| W2 | Fail | Note icon on white passes. The Home tab icon fails (G-A11Y-2). |
| W3 | Pass (static) | No new custom control. "Continue" is still an `ElevatedButton`, and the tabs are still `BottomNavigationBar` items. |
| W4 | Pass (static) | The diff changes no focus or overlay styling. |
| W5 | Pass (static) | The diff adds no sticky element or dialog over content. |
| W6 | Pass | "Continue" is 191x51 dp (`lib/main.dart:150-152`). Three tabs give wider targets than four. |
| W7 | N/A | No drag action is added. The new scroll view is ordinary scrolling. |
| W8 | N/A | The app has no login. |
| W9 | N/A | The diff adds no input. |
| W10 | Pass | The diff adds no form control. All three tabs have labels. |
| W11 | Pass (static) | The note is one `Semantics` container (`lib/widgets/crop_cards.dart:177-181`). Its text gives the meaning. The removed "test" tab takes a dead control away. |
| W12 | Pass (static) | `liveRegion: true` on the note. The AC9 test checks one node, the flag and the exact words. TalkBack was not run. |
| W13 | Pass, static only | The Welcome page scrolls, so "Continue" stays reachable at 200% and in landscape. Its side padding drops to zero below 293 dp, so 320 dp fits. The note text is in `Expanded` and wraps. Tests cover 360x640 at scale 2, not 320 dp. |
| W14 | Pass | The note has an icon and text. |
| W15 | Pass | The Welcome picture is decorative and has no label, as before. The note icon repeats no information that the text lacks. |

## Type and scope check
- `CI_RESULTS` reads exactly `base: fail` and `head: pass`.
- The note is the only new UI. The spec (D11) covers it as the error state of the fix.
- I found no UI change outside the spec's scope.

## Outside my lens (no severity)
- `lib/main.dart:124-132` — the title has no `textAlign`, so at large text it probably wraps left-aligned against the screen edge. This predates the diff.
