# Triage — fix-wrong-sensor-advice, Atlas (spec gate) round 1

- **Date:** 2026-12-24
- **Report:** `docs/reviews/fix-wrong-sensor-advice-atlas-r1.md`. Verdict: READY,
  with four minor findings.
- **State:** approved by the owner on 2026-12-24, with option (b) for A2.
- **Round 2:** not necessary. Round 1 has no blocker and no major finding.

| ID | Problem | Group | Proposal |
| --- | --- | --- | --- |
| A1 (minor) | The spec says "first line" of the card, but the first line is the plant name. | Clear fix | D4 names the status line. The plant name stays above it. |
| A2 (minor) | No test can prove that the alert check skips a missing reading, because the alerts never fire today. | Your call | Option (b): the alert check and the cards use the same tested number rule. The skip gets its own test in the alerts pull request. [code: lib/FuzzyLogic.dart] |
| A3 (minor) | A sensor can be on and send a reading with one value missing. The card then also says "Check that the sensor is on." The spec does not name this case. | Clear fix | The risk table names this case as accepted. |
| A4 (minor) | The spec gives a lint limit of 93, but does not say where this number comes from. | Clear fix | The spec gives the command and the commit: `flutter analyze --no-fatal-infos --no-fatal-warnings` on `77fb250`. |
