# Triage — fix-wrong-sensor-advice, Argus (code gate)

- **Date:** 2026-12-24
- **Reports:** `docs/reviews/fix-wrong-sensor-advice-argus-<lens>.md`, five lenses
- **Result:** no blocker and no major finding. No lens returned FAIL, so no lens
  ran again.
- **Decided by:** Sage (advisor), for the owner to review.

## Fixed after the review

| ID | Severity | Problem | Fix |
| --- | --- | --- | --- |
| G-COR-1 | minor | No page test requires the correct advice for a decimal reading | A new test sends a live reading with decimals and checks all lines of the cards. It fails if the app reads only whole numbers |
| G-DOC-1 | minor | The plan says that a part of AC9 can pass before the fix, but it fails | The plan line is corrected. It is outside the approved part of the spec |

Argus did not review these two fixes. They do not change app code.

## Later

| ID | Severity | Problem | Reason |
| --- | --- | --- | --- |
| G-A11Y-1 | minor | A screen reader does not announce that a card changes from "No reading yet" to advice | Older than this change. An announcement for each card would be too much |
| G-UX-1 | minor | If the phone is offline, a new plant still says "Check that the sensor is on." | The owner approved the words (D1). The second pull request of Phase 2 is the place to consider it |
| G-DOC-2 | minor | The spec says that the regression test file has 20 tests, and it now has 50 | The line describes the reproduction, and it is in the approved part of the spec |
