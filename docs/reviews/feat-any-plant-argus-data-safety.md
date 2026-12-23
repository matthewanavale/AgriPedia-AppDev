# Argus (code gate) review — Track any plant, with a soil range that fits it — lens: data-safety

**Verdict:** PASS
**Reviewer must clear before approving:** no (the lens is critical, but it has no blocker)

This was a static review. I did not run the tests. The data surface is the `crops` list in `shared_preferences` and the Firebase reads. There is no SQL database.

## Findings
| ID | Severity | Rubric item | Finding (input → failure → who is affected) | Evidence | Suggested fix |
|---|---|---|---|---|---|
| — | — | — | None | — | — |

## Rubric coverage
| Item | Result | What I checked |
|---|---|---|
| D1 New migration only | N/A | The diff has no migration file. The stored format gets one added key, `soilNeed`. The seven old keys keep their names and types (`lib/CropData.dart:27-38`). |
| D2 Data loss | Pass | No stored key is removed or narrowed. `updateCropData` changes only the values it receives, so a reading from the manager or the Dashboard keeps `soilNeed`, name, and date (`lib/CropManager.dart:107-120`, `lib/Dashboard.dart:168-174`). Edit sends no name when the name is unchanged, and it returns an unreadable date as stored (`lib/CropFormPage.dart`, `_save`). A late reading cannot add a removed crop again, because an update of an unknown ID does nothing. `prefs.clear()` in `clearCrops` is older code with no caller in `lib/`. |
| D3 Live data | Pass | The change only reads Firebase. The three nested listeners become one query, `orderByKey().limitToLast(1)`. The scan check uses `limitToFirst(1).get()` (`lib/SensorSource.dart:26-34`). `_syncConnections` keeps one subscription for each ID. |
| D4 Rollback | Pass | The diff shows that the old `fromMap` reads only the seven old keys, so it ignores `soilNeed`. The old `toMap` drops the key on the next save. This matches the spec, which says that the user must answer the soil question again. |
| D5 Reverted migration | N/A | This is not a revert. |
| D6 Parameterized queries | Pass | There is no SQL. The scanned code becomes a Firebase path. `isSensorCode` rejects an empty code, `. # $ [ ] /`, and control characters before the read (`lib/SensorSource.dart:38-41`, `lib/AddCrop.dart`, `_onCode`). A scanned code cannot reach a nested path. |
| D7 Defaults and nulls | Pass | `SoilNeed.fromStored` accepts any `Object?` and gives `damp` for a missing, null, unknown, or non-string value. `test/crop_data_test.dart` loads the exact old JSON and checks all seven values, and it checks `null`, `'swamp'`, `''`, and `42`. This meets the `CropData` compatibility rule in `CLAUDE.md`. Empty or non-finite soil values give "No reading yet". |
| D8 Backfill | Pass | There is no separate backfill. Old crops get `damp` at load, and the key is written at the next save. A repeat gives the same result, and a stop before the save leaves the old, readable JSON. |
| D9 Personal data | Pass | The plant name uses the existing `name` field. The form invites the user to add the plant's spot. The changed code stores it only in `shared_preferences` and does not send it to Firebase. The user can delete the crop. |

I also checked the order of saves and loads. `saveCrops` builds the list after its `await`, so it writes the current list. A Home reload that starts after an edit reads the edited value.

## Type and scope check
- `feat` is correct. The change adds behavior and one stored key.
- The changes to `lib/CropData.dart` and `lib/CropManager.dart` match spec decisions D7, D8, D19, and D23, and plan steps 2 and 5.
- `lib/load_savecrop.dart` is unchanged and has no caller in `lib/`. It uses `CropData`, so it handles the new key too.
- I found no change to stored data or Firebase paths outside the spec.

## Outside my lens (no severity)
- `lib/CropManager.dart:37-42` — `putIfAbsent` keeps a subscription after a stream error or a stream end. If Firebase cancels the listener (for example, permission denied), a return to Home does not reconnect it. The old code added new listeners on each load.
- `lib/CropManager.dart:150` — older code, not changed here: one unreadable stored entry makes the whole load throw. The list then stays empty after a cold start, and a later "Save crop" would overwrite the stored list. I found no path in this change that writes such an entry.
