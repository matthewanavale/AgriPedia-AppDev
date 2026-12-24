# Argus (code gate) review — Stop the app lockout and the loss of saved plants — lens: ux

No visual check: static review only. I did not run any tests.

**Verdict:** PASS_WITH_ADVISORIES
**Reviewer must clear before approving:** no (lens is advisory per adapter)

## Findings
| ID | Severity | Rubric item | Finding (input → failure → who is affected) | Evidence | Suggested fix |
|---|---|---|---|---|---|
| G-UX-1 | major | N1, N9 | A plant is damaged. The note says "You can add it again with Add Crop." The user adds it and returns to Home. The same words still show above the new plant, and nothing clears them. The user can think the add failed. There is no dismiss control, so the warning stays on every Home view. The spec accepts this (D2, D8), so the human decides. | `lib/widgets/crop_cards.dart:190-195`; `lib/CropManager.dart:199-202` (damaged entries are always saved again); `lib/AddCrop.dart:54-63` (the add is allowed) | Smallest change: add words such as "This message stays after you add the plant again." Or add a control that hides the note and keeps the entry. Both change D7 or D2. |
| G-UX-2 | minor | N6 | The note gives a count only. A user with several plants must remember which one is missing to know which sensor to scan. | `lib/widgets/crop_cards.dart:189-195` | Show the name or sensor ID when it can be read from the entry. Otherwise, tell the user to check the list for the missing plant. |
| G-UX-3 | minor | N6, N7 | The note is at the top of Home. The Add Crop button is last, below the summary, the task list and the weather card. On a 360x640 phone, the layout values show that the user must scroll to find it. The note does not say where it is. | `lib/HomePage.dart:157-167`, `:242`, `:271` | Say "with the Add Crop button at the bottom of this page". |
| G-UX-4 | minor | N4, N9 | All entries are damaged. The note says the plants are "still saved on this phone". Below it, the page says "No Crops Found. Please Add a Crop First." The two messages conflict. The Analysis tab shows its normal empty text with no explanation. The spec accepts this (D12, D2). | `lib/HomePage.dart:198`, `:250`; `lib/AnalysisPage.dart:76` | Change the empty text when `damagedCount > 0`. |
| G-UX-5 | minor | N1 | At text scale 2 on 360x640, or in landscape, "Continue" is reached only by a scroll. The page has no scrollbar or other cue, so a user can miss that more content is below. | `lib/main.dart:99-105`, `:149-172` | Wrap the scroll view in a `Scrollbar` with `thumbVisibility: true`, with a shared controller. |

## Rubric coverage
| Item | Result | What I checked |
|---|---|---|
| N1 | Findings G-UX-1, G-UX-5 | The note follows each load (`CropManager.dart:167-190`). The note state after a re-add. The Welcome scroll. |
| N2 | Pass | The note uses "saved plant", "this phone" and "Add Crop". It shows no code or internal name. The "test" label is removed. |
| N3 | Pass, see G-UX-1 | The note does not block the page. "Continue" still pushes a route, so back works. There are no new dialogs or long operations. |
| N4 | Finding G-UX-4 | "Add Crop" matches the button label (`HomePage.dart:349`). The note copies the card style. The bar has three items and three pages. |
| N5 | Pass | The note offers no destructive action. Saves keep damaged entries (`CropManager.dart:199-202`), and a re-add is allowed. |
| N6 | Findings G-UX-2, G-UX-3 | What the user must remember to follow the note. With three items, the bar uses its fixed style, so all tab names show. |
| N7 | Pass | No new task needs a shortcut or a bulk action. |
| N8 | Pass | The note shows only when the count is above 0. The dead tab is gone. The Welcome content is unchanged and the picture shrinks. |
| N9 | Findings G-UX-1, G-UX-4 | The note says what failed, that the data is kept, and what to do next. It has the correct singular and plural forms. |
| N10 | Pass, see G-UX-3 | The help text is in the note itself, on the page that has the action. |
| U1 | Pass | Success: no note. Partial failure: note and cards. All damaged: note and empty texts. Loading is unchanged: no new indicator, and the empty texts can show until the local load ends. |

## Type and scope check
- `CI_RESULTS` has exactly `base: fail` and `head: pass`.
- The UI changes (note, Welcome layout, tab removal) are all in the spec scope. I found no UI change outside it.
- The note is new UI in a `fix`. D11 treats it as the error state of the corrected load. From this lens I accept that.

## Outside my lens (no severity)
- None.

Files are under `/home/user/AgriPedia-AppDev`. The spec is `/home/user/AgriPedia-AppDev/docs/specs/fix-app-lockout-and-lost-plants.md`.
