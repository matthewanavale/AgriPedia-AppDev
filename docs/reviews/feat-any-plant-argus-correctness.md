# Argus (code gate) review — Track any plant, with a soil range that fits it — lens: correctness
**Verdict:** PASS_WITH_ADVISORIES
**Reviewer must clear before approving:** no (lens is advisory per adapter)

## Findings
| ID | Severity | Rubric item | Finding (input → failure → who is affected) | Evidence | Suggested fix |
|---|---|---|---|---|---|
| G-COR-1 | minor | K5 Error paths | A sensor listener gets an error that ends it, such as permission denied from the database rules. The error is logged, but the dead subscription stays in `_connections`. `putIfAbsent` then never reconnects that sensor, not even when the user returns to Home. The old code attached new listeners on each `loadCrops()`. The user sees old readings until an app restart, or until they delete and add the crop. | `lib/CropManager.dart:36-43` | In `onError`, cancel the subscription and remove the entry, so that the next sync reconnects. Add a test. |
| G-COR-2 | minor | K2 Tests can fail | The AC21 test only rejects titles that contain "Soil". A new soil alert with a title such as "Water now" passes. There is also no positive control that the fake sender is wired, because no current status string contains "High" or "Low". | `test/home_page_test.dart:130-143` | Assert `sent` is empty, because this data should send nothing. |

## Rubric coverage
| Item | Result | What I checked |
|---|---|---|
| K1 Acceptance criteria | Pass, AC24 unverified | I traced the code for AC1–AC34 and matched the tests to them. I found no unmet criterion. I ran nothing, so the test results, the AC24 commands and the 149-issue baseline are unverified. |
| K2 Tests can fail | Minor | G-COR-2. The other new tests assert real output: the limit tables, stored JSON, listener counts and screen text. The fake source counts listen and cancel. |
| K3 No weakened tests | Pass | Only the two old soil tests are removed. D20 authorizes this, and `test/soil_advice_test.dart` replaces them. |
| K4 Edge cases | Pass | Soil limits, rounding, clamp, NaN and Infinity. Graphemes in the 40-character limit. Unreadable and future dates. Repeat scans, back during a check, late answer after the 10-second timeout, repeated `loadCrops`. |
| K5 Error paths | Minor | G-COR-1. The scan check handles a failed read and a timeout. A reading that cannot be parsed keeps the old values. |
| K6 Boundaries | Pass | No caller of the removed soil functions remains in `lib/`. `main.dart`, `Provider.dart` and the `Dashboard.dart` call to `updateCropData` still fit. An old crop loads as `damp`. |
| K7 Imports and names | Pass | The new imports and files exist. I checked the `mobile_scanner` 4.0.0 source: the widget disposes its controller, so "Try again" builds a new one. |
| K8 Scope | Pass | The changes match the plan. The extras are small (`scrolledUnderElevation`, edit and delete tooltips) and support the redesigned cards. |
| K9 Type claim | Pass | `feat` with new behavior matches the diff. |
| K10 Regression evidence | Not applicable | The type is not `fix`. |

## Type and scope check
- The `feat` / Critical claim is correct. The diff changes `lib/FuzzyLogic.dart`, `lib/CropManager.dart` and `lib/CropData.dart`.
- I found no change outside the spec scope that matters.
- No visual check: static review only.

## Outside my lens (no severity)
- One remark about older code is not in this public file. The owner has it.
- `lib/WeatherPage.dart:87-88` — the real weather card keeps a fixed size. The AC33 test uses a fake card, so it does not show how the real card behaves at 200% text.
