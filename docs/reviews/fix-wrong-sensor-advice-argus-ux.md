# Argus (code gate) review — Correct the advice for missing readings, decimals, and light — lens: ux

No visual check: static review only.

**Verdict:** PASS_WITH_ADVISORIES
**Reviewer must clear before approving:** no (lens is advisory per rubric)

## Findings
| ID | Severity | Rubric item | Finding (input → failure → who is affected) | Evidence | Suggested fix |
|---|---|---|---|---|---|
| G-UX-1 | minor | N9 | A new plant has no reading, and the phone is offline or the sensor read fails. The card says "Check that the sensor is on." The sensor can be on, so the gardener checks the wrong thing and gets no hint about the internet connection. The same words show when a live reading lacks one key. The spec accepts that second case (A3), but does not name the failed read. | `lib/HomePage.dart:302-308`; `lib/FuzzyLogic.dart:26-30`; `lib/CropManager.dart:53-57`, `:94-96` | In a later change, give a failed read its own words, for example "Check your internet connection and the sensor." |

The soil card already uses these words. This change extends them to three more cards. It is still much better than the earlier advice for 0.

## Rubric coverage
| Item | Result | What I checked |
|---|---|---|
| N1 | Pass | A missing reading now shows "No reading yet" (`HomePage.dart:310-338`). The code path updates the card when a reading arrives. AC7 has a test for this; I did not run it. |
| N2 | Pass | The labels "Temperature", "Humidity", "Light" and the words are plain. No "N/A" or "null" reaches a task card. |
| N3 | N/A | The diff adds no operation, dialog or navigation. |
| N4 | Pass | The three cards reuse the words and icon of the soil card. Valid cards keep "Status:" and missing cards name the measurement. This is deliberate (D4, D6), and the valid status sentences also name the measurement. |
| N5 | N/A | No input or destructive action changes. |
| N6 | Pass | Each missing card shows the plant name and the measurement (`crop_cards.dart:153-159`). |
| N7 | N/A | No repeated user task changes. |
| N8 | Pass | No new element. A missing card has the same three lines. A new plant shows four similar cards, which the spec accepts. |
| N9 | Finding | G-UX-1. |
| N10 | Pass | The task line gives the next step next to the status. |
| U1 | Pass | Empty and success states are deliberate. Loading and error behavior do not change (see G-UX-1 for the error words). Light 201 to 279 now gives "moderate" (`FuzzyLogic.dart:96`, `:110`). |

## Type and scope check
- `CI_RESULTS` has exactly `base: fail` and `head: pass`. The type `fix` is consistent with this.
- The UI changes stay in scope: the three task cards and the light band. I saw no change to the Dashboard, the soil advice or the stored format.
- I did not run tests, lint or the build.

## Outside my lens (no severity)
- `lib/HomePage.dart:53` — The alert check looks for "High" and "Low", but the status texts use lower case. The spec leaves this to the alerts pull request.
