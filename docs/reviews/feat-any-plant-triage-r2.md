# Triage — feat-any-plant, Atlas (spec gate) round 2

- **Report:** `docs/reviews/feat-any-plant-atlas-r2.md` (REVISE, no blockers)
- **Date:** 2026-12-23
- **Human decision:** "Apply the final fixes"

| ID | Severity | Problem | Group | Decision | In the spec |
| --- | --- | --- | --- | --- | --- |
| B1 | major | "One live connection" is not defined | Your call | One listener for each crop, on the newest date only | D19, AC30, AC31 |
| B2 | major | Back from the Add screen has no destination | Your call | Go to the Home page | D24, AC10 |
| B3 | major | The Home page does not scroll and is too tall | Your call | Make the page scroll | D25, AC33 |
| B4 | minor | The Dashboard opens its own connections | Clear fix | Out of scope | Scope |
| B5 | minor | It is not clear which cards show the soil result | Clear fix | Home page only | D26 |
| B6 | minor | Very old dates can crash the date picker | Clear fix | Define a readable date | D27, AC27 |
| B7 | minor | The crop card has a bar that is always green | Clear fix | Remove the bar | D28 |
| B8 | minor | The soil result icons have no names | Clear fix | Name them in the table | Soil results |
| B9 | minor | The known debt entry does not change | Clear fix | Update the entry | Scope |
| B10 | minor | The status line is old | Clear fix | Update the line | Council status |

Sage proposed one more change, and the human accepted it: remove the QR button
that opens a page that does not exist (D29, AC34).

No finding was disputed. No blocker was overridden. Round 2 is the last Atlas
round, so Atlas did not check these edits.
