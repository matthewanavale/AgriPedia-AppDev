# Triage — fix-app-lockout-and-lost-plants, Argus (code gate)

- **Reports:** `docs/reviews/fix-app-lockout-and-lost-plants-argus-<lens>.md`, six lenses
- **Result:** no blocker. No lens returned FAIL, so no lens ran again.
- **Decided by:** the repository owner chose the two visual fixes on 2026-12-24.
  Sage (advisor) made the other decisions, for the owner to review.

After the reviews, Sage rendered the Welcome page and the Home page from a test
at four phone sizes and at text scale 2. The images confirmed G-UI-1.

## Fixed after the review

| ID | Severity | Problem | Fix |
| --- | --- | --- | --- |
| G-UI-1 | minor | On a small phone, the sides of the Welcome picture end in hard edges | The picture fills the width, and the top of the sky is cropped. A box that is wider than it is high still shows the whole picture |
| G-UI-2 | minor | With large text, the Welcome title is not in the center | The title is in the center |
| G-A11Y-2 | major | The tab names that now always show have too little contrast | The names and the Home icon use `#455A64`, the gray of the other two icons |
| G-DOC-1 | minor | The status line of the spec was old | Corrected |

Argus did not review these fixes. New tests cover the picture fit and the
contrast of the tab names.

## Later

| ID | Severity | Problem | Reason |
| --- | --- | --- | --- |
| G-UX-1 | major | The note stays after the user adds the plant again | The owner approved this (D2, D8) |
| G-A11Y-1 | major | With very large text, the white title is over a light background | The colors are out of scope. Recorded as known debt |
| G-A11Y-3 | major | "Continue" has too little contrast | Older than this change. Recorded as known debt |
| G-DS-1 | minor | If the first storage read of the phone fails and a later one works, a new plant can replace the stored list | Older than this change, and rare. Needs its own fix |
| G-DS-2 | minor | A sensor reading during `clearCrops` can write the plants back | No code calls `clearCrops` |
| G-UX-2, G-UX-3 | minor | The note does not name the plant, or say where "Add Crop" is | The owner approved the words (D7) |
| G-UX-4 | minor | With only damaged entries, the note and the empty text conflict | The owner approved this (D12) |
| G-UX-5 | minor | No scroll bar shows that the Welcome page scrolls | Only for large text and landscape |
| G-DOC-2, G-DOC-3 | minor | Two sentences of the spec are not exact | They are in the approved part of the spec. The next sentences and the repro report give the exact facts |
