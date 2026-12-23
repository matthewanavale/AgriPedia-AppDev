# Argus (code gate) review — Track any plant, with a soil range that fits it — lens: docs-accuracy
**Verdict:** PASS_WITH_ADVISORIES
**Reviewer must clear before approving:** no (lens is advisory per adapter)

## Findings
| ID | Severity | Rubric item | Finding (input → failure → who is affected) | Evidence | Suggested fix |
|---|---|---|---|---|---|
| G-DOC-1 | minor | R4 Matches the code | The change moves the crop manager's Firebase read into `lib/SensorSource.dart`. The ask-first rule still lists only `CropManager.dart`, `CropData.dart` and `load_savecrop.dart` for Firebase paths. A later agent can change the query in `SensorSource.dart` and see no file-list match. `ask_first` and the `data` surface in the adapter also omit the file, so the change might not be classed Critical. | `lib/SensorSource.dart:19-31`; `CLAUDE.md` "Notes for the agent"; `AGENTS.md:132`; `aidlc.toml:39-50`, `:83` | Add `lib/SensorSource.dart` to these lists. These are gate files, so use a follow-up PR. |
| G-DOC-2 | minor | R4 Matches the code | The repo layout says `CropManager.dart` and `CropData.dart` hold the "Firebase listeners". The listener query is now in `SensorSource.dart`. The layout also does not list `lib/widgets/`. A reader looks in the wrong file. | `CLAUDE.md` "Repo layout"; `AGENTS.md:27`; `lib/SensorSource.dart:27-31`; `lib/widgets/crop_cards.dart` | Update the layout in both files. This can go in the same follow-up PR. |
| G-DOC-3 | minor | R6 No stale status | "Coverage is close to zero" is no longer true for this area. The change adds tests for crop state, storage, soil logic and four screens. An agent can wrongly assume there are no tests to protect this code. | `CLAUDE.md` "Testing conventions"; `AGENTS.md:122`; `test/` (10 test files) | Say that older screens have little or no coverage. |
| G-DOC-4 | minor | R4 Matches the code | The spec says "Each test name starts with its criterion". Three test names do not. | `docs/specs/feat-any-plant.md` "Tests step"; `test/crop_form_page_test.dart:91`, `:118`; `test/home_page_test.dart:198` | Add the criterion prefixes, or say that guard tests have none. |

## Rubric coverage
| Item | Result | What I checked |
|---|---|---|
| R1 Commands exist | Pass | `council.py check --branch` exists (`scripts/council.py:1375-1377`). The `/convene resume <branch>` form matches the skill (`SKILL.md:196-199`). I ran no commands. |
| R2 Paths exist | Pass | The Atlas reports and `.claude/agents/council-atlas.md` exist. The Argus report paths are created at step 6a. `lib/SelectCrop.dart` is described as deleted or dead. |
| R3 Links resolve | Pass | A search of the spec found no Markdown links, and I saw none in the other changed docs. I did not run `council.py links`. |
| R4 Matches the code | Findings G-DOC-1, 2, 4 | These match the code: the soil table, words and icons; the good ranges; the scan messages; D9, D10, D27; implementation plan steps 1-10; the flow; the `UI-GUIDELINES.md` debt entry (`lib/WeatherPage.dart:87` is still 370). |
| R5 One source | Pass | `CLAUDE.md` and `AGENTS.md` agree on the lines cited above. The spec table and `SoilResult` agree. |
| R6 No stale status | Finding G-DOC-3 | The spec status shows 6a, 7 and 8 as pending, which is correct now. A static count of the tests gives 109, which matches "109 app tests". I could not verify "105 fail" or the 149 analyze issues. |
| R7 Writing standard | Pass | The spec and triage prose uses short, plain sentences. |
| R8 Placeholders | Pass | `<name>` and `<lens>` are intentional patterns. I found no unfilled template fields. |

## Type and scope check
- `feat` / Critical is consistent with the diff. It edits `ask_first` files.
- The docs changes are inside the spec scope. The `UI-GUIDELINES.md` edit matches the scope item (B9).
- I did not recompute `what-hash`.

## Outside my lens (no severity)
- `aidlc.toml:83` — `lib/SensorSource.dart` is not in the `data` surface, so a later change to it gets no `data-safety` lens from that glob (related to G-DOC-1).

Files are under `/home/user/AgriPedia-AppDev`. The spec is `/home/user/AgriPedia-AppDev/docs/specs/feat-any-plant.md`.
