# Argus (code gate) review — Track any plant, with a soil range that fits it — lens: a11y

No visual check: static review only.

**Verdict:** PASS_WITH_ADVISORIES
**Reviewer must clear before approving:** no (lens is advisory per adapter)

## Findings
| ID | Severity | Rubric item | Finding (input → failure → who is affected) | Evidence | Suggested fix |
|---|---|---|---|---|---|
| G-A11Y-1 | major | W11 (also WCAG 1.3.1 and 1.3.2) | With two or more crops, the summary cards are not semantic containers. Flutter orders nodes by vertical band first. A screen reader therefore reads all names, then all soil results ("Kamatis, Rosemary, Too dry, Good"). A blind user can attach a result to the wrong plant and water it wrongly. I confirmed this from the sorting code, not on a device. | `lib/widgets/crop_cards.dart:92-108`, `lib/HomePage.dart:225-231`; Flutter 3.16 `semantics.dart:3157-3199` (`_childrenInDefaultOrder`) | Wrap each card in `MergeSemantics`, or `Semantics(container: true)`. Add a test of the traversal order with two crops. |
| G-A11Y-2 | major | W13 (1.4.4) | At 200% text, a name is cut to a few characters. The summary card has about 114 px for 30 px text, and the Analysis card about 160 px for 32 px text. "Tomato balcony" and "Tomato backyard" look the same. The Home cards cannot be tapped for the full name. Low-vision users cannot tell which plant needs water. The form help tells users to add the spot, which is the part that gets cut. This follows D17, so the owner decides. | `lib/widgets/crop_cards.dart:40-49,94`; `lib/AnalysisPage.dart:145-155`; `lib/CropFormPage.dart:208` | Let the name wrap, at least at large text scales, or for two to three lines. |
| G-A11Y-3 | minor | W11 (also 2.4.6) | The soil task card no longer says "soil". It reads "Status: Good. Task: No need to water." or "Status: No reading yet". The other three cards name their measure in the status. A screen-reader user must infer the measure from the order. | `lib/HomePage.dart:325-332`; `lib/FuzzyLogic.dart:40-49` | Use "Soil: Good" as the status line, or add a semantic label that says soil. |
| G-A11Y-4 | minor | W12 (also 2.4.2) | After a scan, the form replaces the scanner. It has no `AppBar` title and no `namesRoute`, so the screen reader does not announce the new screen. The Edit screen has the same gap. | `lib/CropFormPage.dart:133-155`; `lib/AddCrop.dart:92-94` | Add `namesRoute: true`, with a label, to the title semantics. |
| G-A11Y-5 | minor | W11 | Each Analysis card has buttons named only "Edit crop" and "Delete crop". With several crops, the names repeat, and the delete dialog says only "this item". A user can delete the wrong crop. The card body that opens the Dashboard also has no button role or hint. | `lib/AnalysisPage.dart:132-168,170-195,204` | Put the crop name in each tooltip and in the dialog. Mark the card body as a button. |
| G-A11Y-6 | minor | W13 | The task list is fixed at 220 dp, with about 190 dp visible. At 200% text, one card with a wrapped status and task is likely taller than that. Users with large text must read it in a small scroll area inside a scrolling page. The content stays reachable. D25 keeps this design. | `lib/HomePage.dart:272-295` | Let the list grow and use the page scroll only. |

## Rubric coverage
| Item | Result | What I checked |
|---|---|---|
| W1 Text contrast | Pass | Computed from code colours: white on green buttons, Analysis lime on green (about 6:1), dark and error text on white or the page background. |
| W2 Non-text contrast | Pass | Field borders, radio mark (not the card outline alone), leaf icon (about 5:1). |
| W3 Keyboard | Pass (static) | Actions use standard Material buttons, `InkWell`, radio tiles and a text field. No custom focus trap. Not run with a keyboard. |
| W4 Focus visible | Pass (static) | The name field has a focused border. Other controls keep the default Material focus highlight. Visibility not seen. |
| W5 Focus not obscured | Pass | The new screens have no sticky footer or overlay. |
| W6 Target size | Pass | `IconButton` edit and delete, buttons of 50 and 52 dp, date field of at least 56 dp. |
| W7 Dragging | N/A | No drag-only action. Scrolling is the only gesture. |
| W8 Authentication | N/A | The app has no login. |
| W9 Redundant entry | Pass | Edit fills the stored name, soil need and date. |
| W10 Labels | Pass | Name, soil and date fields have visible labels. The name label and help are merged with the field. |
| W11 Name, role, value | Findings | G-A11Y-1, 3, 5. Radio tiles and the date button expose their role and state through standard widgets. |
| W12 Status messages | Finding | `liveRegion` is set on "Checking the sensor", the scan messages and the name error. Speech was not verified on Android or iOS. See G-A11Y-4. |
| W13 Resize and reflow | Findings | G-A11Y-2, 6. The form and scan messages scroll. The Flutter date picker limits its own text scale to 130%, which is framework behaviour. |
| W14 Color alone | Pass | Soil results use words and an icon. The selected choice has a radio mark. The name error has text and an icon. |
| W15 Text alternatives | Pass | The leaf and status icons are decorative and have no label. The text beside them gives the meaning. Edit and delete SVGs are named by tooltips. |

## Type and scope check
- The UI changes I reviewed match a `feat` and the spec scope. I found no accessibility-relevant change outside it.
- The existing screen-reader test checks only that the full name is present (`test/home_page_test.dart:203-214`). It does not check reading order, so G-A11Y-1 passes the tests.

## Outside my lens (no severity)
- None.
