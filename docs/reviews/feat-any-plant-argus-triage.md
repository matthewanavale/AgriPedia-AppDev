# Triage — feat-any-plant, Argus (code gate)

- **Reports:** `docs/reviews/feat-any-plant-argus-<lens>.md`
- **Verdicts:** data-safety PASS. The other five lenses:
  PASS_WITH_ADVISORIES. No blocker and no FAIL.
- **Date:** 2026-12-23
- **Human decision:** pending

## Proposed: fix before the pull request

These fixes agree with the approved spec.

| ID | Severity | Problem |
| --- | --- | --- |
| G-A11Y-1 | major | With two or more crops, a screen reader can read all names first and then all soil results |
| G-UX-1, G-A11Y-3 | major | "Good" and "No need to water." do not say that they are about the soil |
| G-COR-1, G-UX-7 (reconnect part) | minor | After a sensor connection fails, the app does not connect again until a restart |
| G-COR-2 | minor | The test for soil notifications does not catch each new alert |
| G-A11Y-4 | minor | A screen reader does not announce the Add and Edit screens |
| G-UI-1, G-UI-2 | minor | The date picker and the scan messages do not use the app colors |
| G-UI-3 | minor | The icon moves the soil status out of line |

## Proposed: later

| ID | Severity | Problem | Reason |
| --- | --- | --- | --- |
| G-A11Y-2 | major | At large text sizes, a name shows only a few characters | The spec approves one line (D17). A change needs a new approval |
| G-A11Y-6, G-UX-2 | minor | The task list is small, and the soil card is the fourth | The spec keeps the small list (D25) |
| G-UX-3 | minor | No message confirms a save | New behavior |
| G-UX-4 | minor | The form does not show the 40-character limit before the save | New behavior |
| G-UX-5 | minor | An empty stored date shows an empty box | New behavior |
| G-UX-6 | minor | Back discards the input with no question | The spec approves this (AC10, AC15) |
| G-UX-7 (label part) | minor | A card does not say that its reading is old | New behavior |
| G-UX-8 | minor | A camera with no permission shows no words | Older than this change |
| G-UX-9, G-A11Y-5 | minor | The delete dialog and buttons do not name the crop | Older than this change |
| G-DOC-1, G-DOC-2, G-DOC-3 | minor | The project rules do not name `lib/SensorSource.dart` | Gate files need a separate pull request |
| G-DOC-4 | minor | Three test names have no criterion | They are guard tests |

One remark about older code is not in this public file. The owner has it.
