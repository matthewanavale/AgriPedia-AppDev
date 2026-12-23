# Argus (code gate) review — Track any plant, with a soil range that fits it — lens: ux
**Verdict:** PASS_WITH_ADVISORIES
**Reviewer must clear before approving:** no (lens is advisory per adapter)

No visual check: static review only.

## Findings
| ID | Severity | Rubric item | Finding (input → failure → who is affected) | Evidence | Suggested fix |
|---|---|---|---|---|---|
| G-UX-1 | major | N2, N6 | Soil is in range. The crop card shows only the name, a check and "Good". The soil task card shows "Status: Good / Task: No need to water." Neither says "soil". The other three task cards name their measure ("Temperature is…", "Humidity is…", "Light intensity is…"). A gardener can read "Good" as the health of the whole plant, even when another card reports a temperature or light problem. | `lib/widgets/crop_cards.dart:105`, `:142-143`; `lib/HomePage.dart:325-332` | Add a "Soil:" prefix to both places. Keep the table words after it. |
| G-UX-2 | minor | N6, N1 | The crop card shows "Too dry" but not what to do. The soil card is fourth in a 220 dp inner list, after three cards of at least 81 dp each. "Water now." is hidden until the user scrolls inside the list. With several crops it is further down. | `lib/HomePage.dart:272`, `:281-287` | Put the soil card first for each crop. |
| G-UX-3 | minor | N1, U1 | "Save crop" or "Save changes" closes the form with no confirmation. A new crop goes to the end of a horizontal row of 130 dp cards, so from the third crop it can be off screen. On Analysis, a change of soil need alone shows no visible difference. The user cannot tell that the save worked. | `lib/CropFormPage.dart:127`; `lib/HomePage.dart:223-231`; `lib/AnalysisPage.dart:145-164` | Show a snackbar, for example "<name> saved". |
| G-UX-4 | minor | N5 | The 40-character limit is not in the help text or on the field. The user learns it only after pressing Save. | `lib/CropFormPage.dart:221-244`, `:88-89` | Show a counter or state the limit in the help. Do not truncate old long names (AC28). |
| G-UX-5 | minor | N10, U1 | A crop from an older version can have `plantedDate: ''`. On Edit, the date box is blank except for an icon. An unreadable date such as "5/3/24" shows with no hint to pick it again. | `lib/CropFormPage.dart:338` (diff; repo `_dateField`), `:72` | Show "Choose a date" when empty. |
| G-UX-6 | minor | N3, N5 | The user types a name on Add, then presses back. The app discards the scan and the input with no question and goes Home. The user must scan again. Edit also discards changes silently. | `lib/CropFormPage.dart:145-151` (no `PopScope`); `lib/AddCrop.dart` `pushReplacement` | Confirm when the form has changes. |
| G-UX-7 | minor | N1, N9 | A sensor stream fails. The app only logs it. The card keeps the old reading as if it were live. The dead subscription stays in `_connections`, so `putIfAbsent` does not reconnect when the user returns to Home. The crop stays frozen until restart. | `lib/CropManager.dart:37-43` | Remove the entry on error. Mark the card as not updating. |
| G-UX-8 | minor | N9, U1 | Camera permission is denied or the camera fails. The scanner shows a black box with a white error icon, with no words and no next step. This existed before. | `lib/AddCrop.dart` `_scanner`, no `errorBuilder`; `mobile_scanner-4.0.0/lib/src/mobile_scanner.dart:109-115` | Add an `errorBuilder` that says how to allow the camera. |
| G-UX-9 | minor | N5, N6 | The delete dialog asks "delete this item?" and does not name the plant. Users can now track many similar plants. This existed before, and the spec keeps the question. | `lib/AnalysisPage.dart:203-204` | Name the crop in the dialog. |

## Rubric coverage
| Item | Result | What I checked |
|---|---|---|
| N1 | Findings 3, 7 | The "Checking the sensor" state exists and is announced. Save feedback and stream failure are gaps. |
| N2 | Finding 1 | Soil-need labels, examples and result words are plain. No internal codes show in the new screens, apart from the sensor ID as a fallback name. |
| N3 | Finding 6 | Back works on the scanner, the check, Add and Edit. A late check result opens no screen. The date picker can be cancelled. |
| N4 | Pass | Both forms share one page. Save labels and titles follow the spec. The green, corners and font match Home. |
| N5 | Findings 4, 6, 9 | Damp and today are the defaults. Future dates are blocked. Repeat scans are ignored. Delete still confirms. |
| N6 | Findings 1, 2 | Names show on every card. Each soil choice shows its range and examples. |
| N7 | Pass | The paths are short. The task needs no bulk action or filter. |
| N8 | Pass | The forms have three fields and one main action. The always-green bar and the dead QR button are removed. |
| N9 | Findings 7, 8 | The four scan messages match the spec, say what to do and offer "Try again". The widget disposes the old controller, so a new scanner can start. The name error sits by the field and scrolls into view. |
| N10 | Finding 5 | The name and soil fields have inline help. |
| U1 | Findings 3, 5, 8 | Loading, error and "No reading yet" states exist. Home keeps its empty states. |

## Type and scope check
- `feat` fits: there are new screens, a new stored key and new behavior.
- I saw no UI change outside the spec scope. The `scrolledUnderElevation` changes support the new Home scroll and the new form.

## Outside my lens (no severity)
- `lib/HomePage.dart:299-322` — a new crop with empty readings is parsed as 0. It shows "Move the plant to a warmer location" until data arrives. The spec puts missing temperature, humidity and light values out of scope.
