# Triage — feat-any-plant, Argus (code gate)

- **Reports:** `docs/reviews/feat-any-plant-argus-<lens>.md`
- **Verdicts:** data-safety PASS. The other five lenses:
  PASS_WITH_ADVISORIES. No blocker and no FAIL.
- **Date:** 2026-12-23
- **Human decision:** "Apply the seven fixes"

## Fix before the pull request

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

### The seven fixes

1. G-A11Y-1: each Home crop card and each Home task card is one semantic
   container. A test with two crops checks the reading order.
2. G-UX-1, G-A11Y-3: the crop card shows "Soil: <result>". The soil task card
   shows "Soil: <result>" in place of "Status: <result>". The words, the icons, and the advice of the spec table do not change.
3. G-COR-1, G-UX-7: after an error or an end of the stream, the next
   `loadCrops()` closes the old connection and opens a new one. The current
   connection stays until then, so the committed AC31 test does not change. A
   test checks that one connection is active after the next load.
4. G-COR-2: the AC21 test expects no notification at all for its data.
5. G-A11Y-4: the title of the Add screen and of the Edit screen names the
   route. A test checks it.
6. G-UI-1, G-UI-2: the date picker and the text cursor use the app green and
   the Inter font. The scan screen uses the page background.
7. G-UI-3: the icon of the soil task card does not move the start of the status
   line.

Crew can change only these files: `lib/widgets/crop_cards.dart`,
`lib/HomePage.dart`, `lib/CropManager.dart`, `lib/CropFormPage.dart`,
`lib/AddCrop.dart`, and the test files of the plan.

## Later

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
