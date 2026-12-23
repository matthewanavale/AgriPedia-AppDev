No visual check: static review only

# Argus (code gate) review — Track any plant, with a soil range that fits it — lens: ui
**Verdict:** PASS_WITH_ADVISORIES
**Reviewer must clear before approving:** no (lens is advisory per adapter)

## Findings
| ID | Severity | Rubric item | Finding (input → failure → who is affected) | Evidence | Suggested fix |
|---|---|---|---|---|---|
| G-UI-1 | minor | C1, C8 | The user taps "Date planted" or the name field. The date picker, text cursor and selection handles take the default theme, because the app theme sets only `fontFamily: 'Montserrat'`. In Flutter 3.16 this means the Material 3 purple scheme, with Montserrat in the picker. This clashes with the green, Inter form. The plan lists no such deviation. Both Add and Edit users see it. | `lib/CropFormPage.dart:119-125` (no `builder` or theme), `:214-231` (no `cursorColor`), `lib/main.dart:59` | Wrap the picker and form in a local `Theme` with a green `ColorScheme` and Inter. |
| G-UI-2 | minor | C1 | After a scan, the "Checking the sensor" and error states use the default Material 3 surface color. Home, Analysis and the new form use `rgb(246,245,245)`. A successful check therefore changes the background tint between two screens of one flow. | `lib/AddCrop.dart:92-99`, compare `lib/CropFormPage.dart:132-137` | Set `backgroundColor` on the scanner `Scaffold` and `AppBar` to the page background. |
| G-UI-3 | minor | C1, C2 | Only the soil task card puts an icon before "Status:". Its status line starts about 18 dp to the right of its own "Task:" line, and of the status lines on the temperature, humidity and light cards. The four stacked cards look misaligned. | `lib/widgets/crop_cards.dart:63-72`, `:142-143`, `lib/HomePage.dart:327-332` | Put the icon after "Status:", or reserve the same icon space on all status and task lines. |

## Rubric coverage
| Item | Result | What I checked |
|---|---|---|
| C1 Existing components | Findings G-UI-1 to 3 | The plan names `HomePage.dart` as the analog. The form and "Try again" button use its green, 20 dp corners and Inter. The four task cards now share one widget. |
| C2 Spacing and grouping | Pass, apart from G-UI-3 | Form label, help and control are grouped, with 24 to 32 dp between sections. Card spacing on Home and Analysis is consistent. |
| C3 Navigation | Pass | Add is Home, Add Crop, scan, form. Edit is the Analysis tab, then the edit icon. Both are within 3 taps. The plan defines both entries. |
| C4 Wayfinding | Pass | The form has a back button and a 25 pt heading ("Tell us about this plant" or "Edit crop"). The scanner keeps its app bar title and back button. |
| C5 Hierarchy | Pass | The form reads heading, name, soil, date, save. The error view reads icon, title, text, button. |
| C6 Primary action | Pass | The form has one filled button, and the error view has one. The delete icon differs from the edit icon by its glyph and still asks for confirmation. |
| C7 Responsive | Pass (code only) | At 360 dp, the Home lists take the available width up to 370. The page scrolls. The Analysis card uses `Expanded` with a maximum width of 365. The form and error view scroll vertically. The only horizontal scroll is the existing crop strip. The fixed-width weather card is known debt and out of scope. I did not render anything or run the layout tests. |
| C8 Deviations | Pass, apart from G-UI-1 | The Inter font in place of Bricolage has a reason (D14). The nested task scroll is decided in D25. |

## Type and scope check
- `feat` is consistent with what this lens sees: a new form page, new scan states and new soil results.
- I saw no UI change outside the spec scope. The card refactor, the removed crop bar and the removed QR button are all covered by the spec or plan.

## Outside my lens (no severity)
- None.
