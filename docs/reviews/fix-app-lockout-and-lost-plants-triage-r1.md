# Triage — fix-app-lockout-and-lost-plants, Atlas (spec gate) round 1

- **Report:** `docs/reviews/fix-app-lockout-and-lost-plants-atlas-r1.md`
- **Verdict:** READY, with 0 blockers, 0 majors, and 8 minors. Round 2 is not needed.
- **Decided by:** the repository owner, 2026-12-24

| ID | Problem | Group | Decision |
| --- | --- | --- | --- |
| A1 | The log prints the text of stored plants. | Clear fix | Fixed: D14 and AC14. The rule covers all log lines that print stored plants. |
| A2 | The spec did not say what happens to two damaged entries with the same text. | Clear fix | Fixed: D15 and AC2. The app keeps both. |
| A3 | With only damaged entries, the "No Crops Found" text also shows. | Your call | Keep both texts: D12 and AC15. |
| A4 | The spec gave no size rule for the Welcome picture. | Clear fix | Fixed: D10. From 200 to 580 dp. |
| A5 | The cause of S3 had no line numbers. | Clear fix | Fixed in "Root cause". |
| A6 | The tab test did not check which page opens. | Clear fix | Fixed in "Test plan". |
| A7 | The spec did not say if a screen reader announces the note. | Your call | Announce it: D13 and AC9. |
| A8 | D11 cited the wrong source for the type. | Clear fix | Fixed: D11. |

No finding is disputed.
