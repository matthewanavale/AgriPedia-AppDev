# Atlas (spec gate) review — Track any plant, with a soil range that fits it (round 2, reconciled)

- **Date:** 2026-12-23
- **Spec:** `docs/specs/feat-any-plant.md` (commit not checked; branch per spec: `claude/affectionate-turing-dqd47w`)
- **Prompt:** `.claude/agents/council-atlas.md`, `ADAPTER_PATH: aidlc.toml`
- **Cost:** not shown

**Verdict:** REVISE
**Type / class:** claimed feat/Critical → confirmed feat/Critical (touches `ask_first` paths `lib/FuzzyLogic.dart`, `lib/CropManager.dart` and `lib/CropData.dart`, `aidlc.toml:39-43`)
**One-line reason:** Seven of nine round-1 findings are resolved. No blockers remain, but three majors do: the meaning of "one live connection", Back from the Add screen, and the Home page height.

My blind report came first and stands unchanged. This report adds the round-1 follow-up and replaces it as the final round-2 report. All blind findings are kept.

## Findings
| ID | Severity | Check | Finding | Evidence | Kind | Closing condition / options |
|---|---|---|---|---|---|---|
| B1 (rest of A4) | major | Goals are clear | "One live connection" is not defined, and D19/AC30 conflict with AC31. Today each crop has a chain of three listeners: sensor, date, time. If "one" means one listener, there is no "connection to the old one" to close. If it means one chain, AC30 must count something else. The tests cannot be written without a guess. The choice also decides whether the app keeps streaming the full sensor history. | `lib/CropManager.dart:24,32,39`; spec D19, AC30, AC31 | choice | Define the term so that a fake can count it. (a) One chain per crop, at most one listener per level: close to today's code, but the sensor-level listener still reads all history. (b) One listener on the newest date only: less data, but a new query, and AC31 needs new words. |
| B2 (new) | major | Risks: failure path | The spec does not say where Back goes from the Add screen. AC10 says only that nothing is stored. If Back returns to the running scanner, the scanner ignores the same code, so the user is stuck with no message and no "Try again". D18 solves this for failed scans only. | Spec AC10, D18, "Path"; `lib/AddCrop.dart:39`; mobile_scanner 4.0.0 `MobileScanner.kt:82-84,241` (the last code clears only on a new start) | choice | State the destination and test it. (a) Back goes Home: simple, but a new scan needs one more tap. (b) Back goes to the scanner, which starts again: quick retry, but more camera state to manage. |
| B3 (rest of A2) | major | Risks / buildable | AC29 makes cards grow at 200% text, but the spec covers only the *width* of the Home lists. The crop list has a fixed height of 180, and its cards 150. The Home body is a `Column` that does not scroll. Its fixed parts total 675 dp before the app bar and navigation bar, so it is already too tall for a 360×640 phone. Taller cards push the weather card and "Add Crop" further off screen. The tests build cards alone, so they would pass. | `lib/HomePage.dart:153-165,209,320,631`; `lib/WeatherPage.dart:88`; spec Scope "The width of the Home crop list", Test plan | choice | State the page behaviour, with a check that "Add Crop" stays reachable at 360 dp and 200%. (a) The Home page scrolls: small change, but the task list is then a scroll area inside another. (b) The lists keep a fixed height and scroll inside: page layout stays, but less is visible. (c) Accept and record the page overflow as a named risk: the main action can be hidden. |
| B4 | minor | Scope | D19 says "the app", but the Dashboard opens its own three-level chain on each visit and never closes it. Scope names only `lib/CropManager.dart`. | `lib/Dashboard.dart:83,100,116` (no `dispose`) | single | State that the Dashboard connections are out of scope, or include them. |
| B5 | minor | Goals are clear | It is unclear if the Analysis card shows a soil result. Scope puts results on the Home page. D17 and the test plan (AC18, AC19) also name the Analysis page. | Spec Scope, D17, Test plan; `lib/AnalysisPage.dart:148-165` | single | State which cards show the soil result. |
| B6 | minor | Risks | AC27 covers future and unreadable dates, but not very old ones. The date was free text, so "5/3/24" can parse as year 24. That is before any normal first date, and the picker requires its initial date to be inside its limits. | `lib/AnalysisPage.dart:288-293`; Flutter `date_picker.dart:61-62`; spec AC27 | single | Define "can read", and cover a date before the picker's first date. |
| B7 | minor | Fits the codebase | The Home crop card has a bar that is always green. It would stay green next to "Too dry". | `lib/HomePage.dart:347-362` | single | State that the bar is removed, or what it shows. |
| B8 | minor | Goals are clear | AC19 requires an icon with the soil result, but no icon is named for the six results. | Spec AC19, "Soil results" | single | Name the icons, or leave the choice to the plan explicitly. |
| B9 | minor | Completeness | The spec fixes part of the Home width debt but does not say that the debt entry changes. | `docs/UI-GUIDELINES.md:93-94` | single | Add the entry update to scope, leaving the weather card part. |
| B10 | minor | Completeness | Council status says "Stopped at: 2a, before Atlas", but round 1 is done. | Spec "Council status" | single | Update the line. |

## Checklist
| # | Item | Result | What I checked |
|---|---|---|---|
| 1 | Fits the codebase | Pass, with B7 | The code claims hold: formula, empty soil read as 0, nameless crop on scan, open stream, unused `SelectCrop` and tomato/chili fields. D18's scanner claim holds on Android and iOS, if the scanner stops before it starts. |
| 2 | Goals are clear | Fail: B1 | Read all 32 ACs. The soil table has no gaps or overlaps after D9 rounding. |
| 3 | Scope is bounded | Pass, with B4, B5 | Compared in-scope and out-of-scope lists with the ACs. |
| 4 | Risks are named | Fail: B2, B3 | Rollback is sound (`CropData.dart:24-47`). Sensor direction has a release gate. |
| 5 | Plan is buildable | Fail: B1, B3 | Fakes are named for Firebase, scan, lookup, and notifications. |
| feat | Testable ACs; design section | Pass, except B1 | The design section covers path, fields, states, and accessibility. I did not run the commands, so the 149-issue baseline is unverified. |

I do not re-argue the `[you]` decisions. B1 and B3 ask only for what D19 and D17 leave undefined.

## Not mentioned by the spec but affected
- `lib/main.dart:33`, `lib/Provider.dart:6` — both create `CropDataManager()`. A Firebase source passed from outside needs a default, or both must change.
- `lib/load_savecrop.dart` — a second, unused save and load path. It gets `soilNeed` through `CropData`.
- `lib/AddCrop.dart:29` — the QR button opens `/generate`, which is not a route (`lib/main.dart:60-62`). This defect exists today. Users now stay longer on this screen.

*Note by Sage: one remark outside this spec was left out of this public file and
given to the owner directly.*

## Round-1 follow-up (round 2 only)
| ID | Status | Note |
|---|---|---|
| A1 | RESOLVED | D16, AC13, AC16, and AC28 agree on empty and long names. |
| A2 | PARTIAL | D17 and AC29 define the cards, and the width debt is split. The height of the lists and the page is open: B3. |
| A3 | RESOLVED | The "Scan messages" table, D18, and AC25 give the text, the screen, and the retry. B2 is a separate path: Back after a *successful* scan. |
| A4 | PARTIAL | AC30–AC32, the Home tab rule, the fake source, and the AC9 and AC21 tests are added. The counted unit is undefined, and AC31 conflicts with a literal reading: B1. |
| A5 | RESOLVED | D20 removes both functions and replaces their tests. |
| A6 | RESOLVED | D21 accepts the dead entry and fixes the file pattern. |
| A7 | RESOLVED | D22 and AC27 cover what round 1 asked. B6 is a further edge case. |
| A8 | RESOLVED | AC3 lists `NaN` and `Infinity`. |
| A9 | RESOLVED | D23 and AC26 limit the scan check to one child. The live connection is a separate read: B1. |

Three majors remain after round 2, so the run goes to the human. There is no round 3. The human decides B1, B2, and B3.
