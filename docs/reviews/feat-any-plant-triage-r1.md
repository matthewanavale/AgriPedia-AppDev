# Triage — feat-any-plant, Atlas (spec gate) round 1

- **Report:** `docs/reviews/feat-any-plant-atlas-r1.md` (REVISE)
- **Date:** 2026-12-23
- **Human decision:** "Apply all nine fixes"

| ID | Severity | Problem | Group | Decision | In the spec |
| --- | --- | --- | --- | --- | --- |
| A1 | major | The spec allows and blocks a save of an old crop with no name | Your call | Ask for a name. An old long name can stay. | D16, AC13, AC16, AC28 |
| A2 | major | Long names do not fit the Home and Analysis cards | Your call | Shorten the name, show the advice in full, fit 360 dp | D17, AC29, Scope |
| A3 | major | Scan failures have no text and no next screen | Your call | Stay on the scanner with "Try again" | D18, AC11, AC25, Scan messages |
| A4 | major | Live connections have no criterion and no planned test | Clear fix | One connection for each crop | D19, AC30, AC31, AC32, Test plan |
| A5 | minor | The old soil functions and tests are not mentioned | Clear fix | Remove and replace them | D20, Test plan |
| A6 | minor | The adapter names a file that this change deletes | Clear fix | Accept the entry. New files match `lib/*Page.dart`. | D21 |
| A7 | minor | Edit has no rule for future dates | Clear fix | Block them. The picker opens on today. | D22, AC17, AC27 |
| A8 | minor | `NaN` and `Infinity` can crash the app | Clear fix | Show "No reading yet" | AC3 |
| A9 | minor | The scan check reads the full sensor history | Your call | Read one child | D23, AC26 |

No finding was disputed. No blocker was overridden.
