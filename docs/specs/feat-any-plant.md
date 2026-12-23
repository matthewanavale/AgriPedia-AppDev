---
type: feat
class: Critical
surfaces: [app, ui, data, docs]
breaking: false
what-hash: sha256:e1a839f39009afc37060570352923c2a5dc8fb6988d8ad8cc143a36409cfca56
approved-by: matthewanavale
approved-commit: b9091882278151e721dc64f71b2d2d80b0d6e9ea
atlas-rounds: 2
---

# Spec: Track any plant, with a soil range that fits it

- **Date:** 2026-12-23
- **Author:** Sage (advisor), for the repository owner
- **Branch:** `claude/affectionate-turing-dqd47w`, based on `main` @ `3ae6526`.
  The cloud session permits pushes to this branch only. The Council name of
  this change is `feat/any-plant`. Use this name for `council.py check --branch`.

## What & why

A user can add any plant, not only tomato and chili. The user types the plant
name and answers one question about soil. The app then gives soil advice from
the range that fits the plant. Today the app uses one soil range for every
crop, and it finds the crop picture from the sensor ID.

## Terms

- **Soil percent:** the raw soil number, changed to a percentage with the
  existing formula `(raw - 200) / 600 * 100` (`lib/FuzzyLogic.dart:17`).
- **Soil need:** the answer to the soil question: `dry`, `damp`, or `wet`.
- **Good range:** the soil percent range for a soil need.
- **Soil result:** the short words that compare the soil percent with the good
  range, for example "A little dry".

## Decisions

| # | Decision | Source |
| --- | --- | --- |
| D1 | The plant name is free text. There is no list of plants. | [you] |
| D2 | The good ranges are: `dry` 20–40%, `damp` 50–70%, `wet` 70–90%. Both limits are in the range. The dry and wet numbers are estimates, and the owner approved them. | [you] |
| D3 | A reading at most 10 points outside the good range gives a gentle message. A reading further out gives a strong message. The table in "Soil results" has the exact words. | [you] |
| D4 | The Add and Edit screens get the new design. The other pages keep their design. | [you] |
| D5 | Photos are not in this change. Each crop shows a leaf icon. | [you] |
| D6 | On the Home page, the soil result replaces the "Condition" word. | [you] |
| D7 | The existing `name` field holds the plant name. The stored crop gets one new key, `soilNeed`. | [code: lib/CropData.dart] |
| D8 | A stored crop with no `soilNeed`, or with a value that is not known, loads as `damp`. This is the range that the app uses today. | [rule] |
| D9 | The app rounds the soil percent to a whole number, limits it to 0–100, and then finds the soil result. Thus the number and the words always agree. | [general] |
| D10 | An empty soil value, or one that is not a number, gives "No reading yet" and no watering advice. Today the app reads it as 0 and says "Please water heavily." A new crop has no reading, so this change must correct that. | [code: lib/HomePage.dart:572] |
| D11 | A soil value with decimals is a valid number. | [general] |
| D12 | The app saves a new crop only when the user presses "Save crop". Today the scan saves a crop with no name. | [code: lib/AddCrop.dart:82] |
| D13 | The scan check reads Firebase one time, not as a stream. Today the stream stays open, closes screens later, and can add a deleted crop again. | [code: lib/AddCrop.dart:67] |
| D14 | The new screens use the Inter font, which is in the app. The design uses Bricolage Grotesque for titles. That font comes with the full redesign. | [doc: docs/UI-GUIDELINES.md] |
| D15 | The new screens store the date as `MM/DD/YYYY`, the format that the app asks for today. | [code: lib/AnalysisPage.dart:293] |
| D16 | On the Edit screen, an empty stored name must get a name before a save. A stored name with more than 40 characters can stay if the user does not change it. (A1) | [you] |
| D17 | On the Home and Analysis cards, a long name shows on one line and ends with "…". On the Home cards, the soil result and the advice always show in full. The cards that this change edits fit a 360 dp phone. (A2) | [you] |
| D18 | After a failed scan, the user stays on the scanner and sees a message with a "Try again" button. "Try again" starts the scanner again, because the scanner ignores a repeat of the last code. (A3) | [you] |
| D19 | The crop manager keeps one live connection for each crop. One live connection is one active Firebase listener on the sensor node, limited to the newest date. It replaces the three listeners of today. It does not read the full history. (A4, B1) | [you] |
| D20 | The new soil result and advice replace `getSoilMoistureStatus` and `getSoilMoistureRecommendation`. The two old functions and their tests are removed. (A5) | [you] |
| D21 | The dead `lib/SelectCrop.dart` entry in `aidlc.toml` stays. It has no effect, and `aidlc.toml` is a gate file. The new screen files match the `ui` glob `lib/*Page.dart`. (A6) | [you] |
| D22 | The user cannot pick a future date on either screen. A future date that is already stored stays until the user picks a new date. (A7) | [you] |
| D23 | The app reads one child of the sensor node to check that it has data. It does not read the full history. (A9) | [you] |
| D24 | The back button on the Add screen goes to the Home page. It does not go back to the scanner, because the scanner ignores a repeat of the last code. (B2) | [you] |
| D25 | The Home page scrolls, so that the user can always reach "Add Crop". The task list keeps its own scroll area. (B3) | [you] |
| D26 | The soil result shows on the Home page only: on the crop card and on the soil task card. The Analysis card does not show it. (B5) | [you] |
| D27 | The app can read a stored date only if it is a real date in the form month/day/year, with a year of four digits, from the year 2000. Other dates count as not readable. (B6) | [you] |
| D28 | The bar on the Home crop card is removed. It is always green, also when the soil is too dry. (B7) | [you] |
| D29 | The QR button at the top of the scanner is removed. It opens `/generate`, a page that does not exist. | [you] |

## Scope

- In scope:
  - The step after a successful scan, and the Edit screen.
  - The `soilNeed` key in stored crops.
  - Soil results and soil advice for each crop on the Home page.
  - The leaf icon in place of the tomato and chili pictures on the Home page
    and the Analysis page.
  - Removal of code that this change makes useless: `lib/SelectCrop.dart` (no
    code uses it), `getPlantCondition`, the two old soil functions (D20), and
    the empty tomato and chili fields.
  - The width of the Home crop list, task list, and their empty cards. They
    are 370 dp wide today, which is known debt in `docs/UI-GUIDELINES.md`.
  - The live connections in `lib/CropManager.dart` (D19).
  - The scroll of the Home page (D25).
  - The known debt entry in `docs/UI-GUIDELINES.md`: the part about the Home
    list width is removed, and the weather card part stays. (B9)
- Out of scope:
  - Photos, manual entry of the sensor code, and the 7-day chart.
  - The rest of the redesign, and the scanner layout.
  - Temperature, humidity, and light: ranges, words, and missing values.
  - Notifications. Soil notifications do not fire today, because the code
    looks for "High" and "Low" and the status text uses small letters. They
    must not start to fire because of this change.
  - The Dashboard page. It shows the raw soil number, and it opens its own live
    connections on each visit. Both stay as they are. (B4)
  - The growing guides.
  - The weather card, and its part of the known debt.
  - The order of dates and times in `lib/CropManager.dart`. The app sorts them
    as text today, and this change keeps that.
  - `assets/Tomato.png` and `assets/Chili.png`. No page uses them after this
    change, but the files stay for a later cleanup.

## Soil results

`low` and `high` are the limits of the good range. `p` is the soil percent
from D9. The first row that matches wins.

| Condition | Soil result | Icon | Advice |
| --- | --- | --- | --- |
| No valid number | No reading yet | question mark | Check that the sensor is on. |
| `p < low - 10` | Too dry | drop | Water now. |
| `p < low` | A little dry | drop | Water lightly. |
| `p <= high` | Good | check | No need to water. |
| `p <= high + 10` | A little wet | waves | Wait before you water again. |
| `p > high + 10` | Too wet | waves | Stop watering. Let the soil drain. |

A `wet` plant cannot get "Too wet", because its limit is 100%. This is
intended.

For a `damp` plant, the advice changes in these places: 30–39% was "Please
water moderately." and is now "Water now."; 40–49% was "Unknown soil moisture
level." and is now "Water lightly."

## Acceptance criteria (this is "done")

Soil logic:
- [ ] AC1. For each soil need, a test checks the soil result and the advice on
  both sides of every limit in the table.
- [ ] AC2. Raw 200 gives 0% and raw 800 gives 100%. Raw 100 gives 0% and raw
  900 gives 100%.
- [ ] AC3. The values `''`, `'N/A'`, `'abc'`, `'NaN'`, and `'Infinity'` give "No reading yet". The
  value `'500.5'` gives a result for 50%.

Stored data:
- [ ] AC4. A crop saved by an older version (the seven keys of today, no
  `soilNeed`) loads with all its values and `soilNeed` = `damp`.
- [ ] AC5. An unknown or null `soilNeed` loads as `damp`, and the app does not
  crash.
- [ ] AC6. A crop with `dry` or `wet` keeps its value after a save and a load,
  and after a new sensor reading arrives from the crop manager or from the
  Dashboard page.

Add:
- [ ] AC7. A scan of a sensor that has data opens the Add screen. No crop is
  stored before the user presses "Save crop".
- [ ] AC8. "Save crop" stores the sensor ID, the name, the date, and the soil
  need. The user goes back to the Home page, and the crop shows there.
- [ ] AC9. The new crop shows readings without an app restart.
- [ ] AC10. The back button on the Add screen stores nothing and goes to the Home
  page. This applies to the system back button too.
- [ ] AC11. Each failure in the table "Scan messages" shows its text and a "Try
  again" button. The user stays on the scanner. The app does not crash.
- [ ] AC12. More scans of the same code during a check open only one screen.
- [ ] AC25. After "Try again", a scan of the same code starts a new check.
- [ ] AC26. The scan check asks for one child of the sensor node only.

Edit:
- [ ] AC13. The Edit screen opens with the values of that crop. A save with no
  change keeps every value. The one exception is an empty name (AC16).
- [ ] AC14. A stored date that the app cannot read shows as it is stored. The
  app keeps it until the user picks a new date.
- [ ] AC27. For a stored date that is in the future or that the app cannot
  read, the date picker opens on today and does not crash. Test values:
  `''`, `'5/3/24'`, `'02/30/2025'`, `'last week'`, and a date in the future.
- [ ] AC28. A stored name with more than 40 characters saves with no change. If
  the user edits it, the 40-character limit applies.
- [ ] AC15. The back button on the Edit screen changes nothing.

Both screens:
- [ ] AC16. An empty name, or a name of only spaces, shows "Type a name for
  this plant" next to the field and does not save. The app removes spaces at
  the ends. The limit is 40 characters.
- [ ] AC17. On the Add screen, "Keep it damp" is selected and the date is
  today. On both screens, the user cannot pick a future date.

Home and Analysis pages:
- [ ] AC18. Two crops with the same soil value and different soil needs show
  different soil results.
- [ ] AC19. The word "Condition" does not show. The soil result shows with the
  icon and the words of the table.
- [ ] AC20. Each crop shows the leaf icon, for every sensor ID.
- [ ] AC21. A load of crops with dry soil and with wet soil sends no soil
  notification.
- [ ] AC29. At 360 dp width, a 40-character name and the longest advice cause no
  overflow on the Home crop card, the four Home task cards, and the Analysis
  card. This is true at normal text size and at 200%. The name can end with
  "…". On the Home cards, the soil result and the advice show in full. A screen reader reads the
  full name.

- [ ] AC33. The full Home page, with three crops, has no overflow at 360×640, at
  normal text size and at 200%. The user can scroll to "Add Crop" and press it.
- [ ] AC34. The scanner has no QR button.

Live connections:
- [ ] AC30. The fake Firebase source counts one active listener for each crop
  after the app loads, after a new crop is added, and after the user leaves
  the Home tab and comes back.
- [ ] AC31. When a newer time or a newer date arrives, the crop shows the newest
  reading. The number of active listeners does not change.
- [ ] AC32. When the user removes a crop, its connection closes. The crop does
  not come back.

Quality:
- [ ] AC22. Tests use fakes. No test calls live Firebase.
- [ ] AC23. The Add and Edit screens have no overflow at 360×640, and at 200%
  text size.
- [ ] AC24. The commands in `aidlc.toml` pass. `flutter analyze` shows no more
  than the 149 issues of today.
- [ ] Human review complete

## Design

The visual reference is the "Name crop" and "Edit crop" screens of the
"AgriPedia app redesign" that the owner reviewed. The photo control is left
out (D5).

- **Path:** Home → Add Crop → scan → Add screen. Analysis → edit icon → Edit
  screen. Both screens are at most three taps from Home.
- **Fields, in order:**
  1. "What are you growing?" — a text field. Help: "Any plant works. Add its
     spot if you grow it in two places."
  2. "How does it like its soil?" — three radio choices. Help: "This sets the
     good range for soil moisture. Not sure? Keep it damp."
     - Let it dry out — Cactus, aloe, rosemary — 20 to 40%
     - Keep it damp — Tomato, chili, eggplant — 50 to 70%
     - Keep it wet — Kangkong, gabi — 70 to 90%
  3. "Date planted" — a field that opens the date picker.
- **Main action:** "Save crop" on Add. "Save changes" on Edit.
- **Wayfinding:** a back button and a title: "Tell us about this plant" or
  "Edit crop".
- **Remove:** the Analysis page keeps its trash icon and its question.
- **States:** loading: "Checking the sensor" after a scan. Error: the scan
  messages below, and the text of AC16. Success: the crop shows in the list. Empty: not
  applicable, because the form always has fields.
- **Accessibility:** each field has a visible label. Touch targets are at least
  48 dp. Text contrast is at least 4.5:1. The selected choice shows a radio
  mark, not color alone. A screen reader announces the error text.

### Scan messages

| Failure | Title | Text |
| --- | --- | --- |
| The code is empty, or it is not a valid Firebase key | That is not a sensor code | Use the square code on the side of your AgriPedia sensor. |
| The user already has the sensor | You already have this sensor | It is saved as "<name>". To change it, go to the Analysis page. |
| The sensor has no data | This sensor has no readings yet | Turn the sensor on and check its Wi-Fi. Then try again. |
| The read fails, or it takes more than 10 seconds | We could not check the sensor | Check your internet connection. Then try again. |

Each message has the "Try again" button. The back button of the scanner goes to
the Home page. If the saved crop has no name, `<name>` is the sensor ID. A valid
key is not empty and has none of these characters: `.` `#` `$` `[` `]` `/`, and
no control characters.

## Rollout and rollback

- **Rollout:** a human builds and releases the app after the merge. There is no
  feature flag.
- **Release gate:** before a release, a human takes one reading in dry soil and
  one in wet soil. The number in wet soil must be higher. If it is lower, do
  not release: the formula gives the opposite advice. This change does not
  cause that problem, but it makes the advice stronger.
- **Rollback:** revert the pull request and release again. The older version
  ignores `soilNeed` and loads the crops. When it saves them, it removes the
  key. After a new upgrade, those crops load as `damp`, and the user must
  answer the soil question again. No other data is lost.

## Risks & edge cases

| Risk | Mitigation |
| --- | --- |
| The dry and wet ranges are wrong for some plants. | The screen shows the range next to each choice. The owner checks the numbers with real plants. The numbers are in one place in the code. |
| The sensor gives a lower number for wetter soil. | The release gate above. |
| A user picks the wrong soil need. | "Keep it damp" is selected first. The user can change it on the Edit screen. |
| Stored crops do not load after the update. | AC4, AC5, and AC6. |
| A sensor fault that gives raw 0 shows "Too dry". | Accepted. Today the app does the same. The app cannot see the difference. |
| Temperature, humidity, and light advice does not fit each plant. | Accepted for this change. These ranges stay the same for all plants. |
| New connection code stops the live readings of older crops. | AC9, AC30, AC31, and AC32, with a fake Firebase source. |

## Test plan

- Unit: soil results for each soil need and limit; `CropData` load and save
  with old, new, and unknown values; the date read and write.
- Unit, crop manager: AC6, AC9, AC30, AC31, and AC32. The manager gets its
  Firebase source from outside, so that a test can give it a fake.
- Widget: the scanner messages and the Add screen, with a fake sensor lookup and
  a fake scan; the Edit screen; the cards on the Home and Analysis pages
  (AC18, AC19, AC20, AC29); the full Home page with a fake weather card (AC33).
- Notifications: AC21, with a fake notification sender.
- The Home page starts the weather and location services. Tests must use a fake
  weather card.
- The old soil tests in `test/fuzzy_logic_test.dart` are replaced (D20).
- Manual check before deploy: the release gate; one scan with a real sensor on
  Android; an update over an installed older version that has saved crops.

## Cost analysis

- **Effort:** medium. The change has two screens, one stored key, and one logic
  file.
- **Cost of NOT doing it:** users who grow other plants get wrong advice.
- **Patch vs refactor vs revamp:** a patch of the current pop-up is faster, but
  the redesign replaces it. A full revamp is too large for one review. This
  spec does the two screens and the soil logic only.

## Implementation plan

### Design (user-facing changes only)

- **Analog:** the green `Color.fromRGBO(0, 105, 46, 1)`, the page background
  `Color.fromRGBO(246, 245, 245, 1)`, the 20 dp corners, and the Inter font of
  `lib/HomePage.dart`. The form follows the "Name crop" and "Edit crop" screens
  of the redesign.
- **Checklist:** `docs/UI-GUIDELINES.md` items 1 to 9, 11, and 12 apply. Item 10
  (long lists) does not apply.
- **States:** the spec section "Design" names them.

### Changes, in order

1. `lib/FuzzyLogic.dart` — modify. The file is in `ask_first`, so the soil
   advice stays in it.
   - Add `enum SoilNeed { dry, damp, wet }` with `low`, `high`, `label`, and
     `examples`. Add `SoilNeed.fromStored(Object? value)`, which gives `damp`
     for a missing or unknown value.
   - Add `enum SoilResult { noReading, tooDry, aLittleDry, good, aLittleWet,
     tooWet }` with `label`, `advice`, and `icon`.
   - Add `static int? soilPercent(String raw)` and
     `static SoilResult soilResult(String raw, SoilNeed need)`.
   - Remove `getSoilMoistureStatus`, `getSoilMoistureRecommendation`,
     `getPlantCondition`, and the empty tomato and chili fields.
2. `lib/CropData.dart` — modify. Add `SoilNeed soilNeed`, with the default
   `damp`. `toMap` writes the key `soilNeed` with `dry`, `damp`, or `wet`.
   `fromMap` uses `SoilNeed.fromStored`. The seven old keys do not change.
3. `lib/CropDate.dart` — create. `DateTime? readCropDate(String stored)` follows
   D27. `String writeCropDate(DateTime date)` gives `MM/DD/YYYY`.
4. `lib/SensorSource.dart` — create. The file is not in `lib/services/`, because
   it reads the sensor data and not an outside API.
   - `abstract class SensorSource` with `Stream<Object?> watchNewestDate(String
     deviceId)` and `Future<bool> hasData(String deviceId)`.
   - `class FirebaseSensorSource implements SensorSource`. It gets the function
     `DatabaseReference Function(String path)`, with a default that uses
     `FirebaseDatabase.instance` only when it is called.
   - `watchNewestDate` uses `orderByKey().limitToLast(1).onValue`. `hasData`
     uses `limitToFirst(1).get()`.
   - `bool isSensorCode(String? code)` follows the "Scan messages" rule.
5. `lib/CropManager.dart` — modify.
   - The constructor is `CropDataManager({SensorSource? source})`. The default
     is `FirebaseSensorSource`, so `lib/main.dart` and `lib/Provider.dart` do
     not change.
   - A map holds one `StreamSubscription` for each sensor ID. `loadCrops` and
     `addCrop` connect only crops that have none. `loadCrops` closes the
     connection of a crop that is not in the list. `removeCrop`, `clearCrops`,
     and `dispose` close connections. A stream error goes to the log.
   - Each event has the newest date. The manager takes the last time key, sorted
     as text, and uses the current parser.
   - `updateCropData` gets the optional value `soilNeed`.
6. `lib/CropFormPage.dart` — create. One page for Add and Edit:
   `CropFormPage.add({required String deviceId})` and
   `CropFormPage.edit({required CropData crop})`, each with an optional
   `DateTime Function() now` for tests. It has the fields, the validation, the
   date picker, and the save. The name check counts characters and shows "Use 40
   characters or fewer" for a name that is too long.
7. `lib/AddCrop.dart` — modify. The states are scan, check, and message. The
   widget gets an optional `SensorSource source` and an optional
   `scannerBuilder(context, onCode)` for tests. The camera is on the screen in
   the scan state only, so "Try again" builds a new scanner (D18, AC12). A
   success uses `Navigator.pushReplacement` to open the form. Thus save and back
   go to the Home page (D24). The QR button is removed.
8. `lib/widgets/crop_cards.dart` — create. `LeafIcon`, `CropSummaryCard`, and one
   `CropTaskCard` for the four task cards, which are copies today. The cards have
   a minimum height and can grow.
9. `lib/HomePage.dart` — modify. Use the new cards. Make the page scroll. Replace
   the 370 width. Remove `path()` and the soil part of `_checkConditions`. Add
   the optional values `weatherCard` and `notify` for tests.
10. `lib/AnalysisPage.dart` — modify. The edit icon opens `CropFormPage.edit`.
    Remove `Popupedit`, `path()`, and the global `name` and `date`. Use
    `LeafIcon`. Fix the width and the long name.
11. `lib/SelectCrop.dart` — delete.
12. `docs/UI-GUIDELINES.md` — modify. The known debt keeps only the weather card
    part.
13. `test/` — `support/fakes.dart`, `soil_advice_test.dart`,
    `crop_data_test.dart`, `crop_date_test.dart`, `sensor_source_test.dart`,
    `crop_manager_test.dart`, `add_crop_test.dart`, `crop_form_page_test.dart`,
    `home_page_test.dart`, and `analysis_page_test.dart` — create.
    `fuzzy_logic_test.dart` — modify: remove the two old soil tests (D20).

### Tests step

- A test that does not compile is not good evidence. In the tests step, Crew also
  adds the new files and the new names of changes 1 to 9 as empty code. The empty
  code compiles and has no behavior. The old functions stay until the build step.
- Each test name starts with its criterion, for example "AC4: ...".
- Layout tests load the Inter fonts from `fonts/`, because the default test font
  is wider than Inter.
- AC26, AC30, and AC31 use fakes only. No test starts Firebase.

### Flow

1. Add: Home → scanner → `isSensorCode` → crop exists? → `hasData`, 10 seconds →
   form → `addCrop` → store and connect → Home.
2. Reading: Firebase → `watchNewestDate` → `updateCropData` → store → cards →
   `soilResult(crop.soil, crop.soilNeed)`.
3. Edit: Analysis → form with the values → `updateCropData` → Analysis.

### Out of plan

- The spec section "Scope" lists what is out of scope.
- No new package. No change to `pubspec.yaml`, `aidlc.toml`, or the platform
  projects.
- A test cannot show that the real camera starts again after "Try again". A human
  checks this on a phone before the release.

## Council status
- [x] 1 branch
- [x] 2 spec
- [x] 2a spec gate, round 1: REVISE, 9 findings fixed (`docs/reviews/feat-any-plant-atlas-r1.md`)
- [x] 2a spec gate, round 2: REVISE, no blockers, 10 findings fixed after the report (`docs/reviews/feat-any-plant-atlas-r2.md`)
- [x] 2a human approval: matthewanavale, 2026-12-23, reviewed commit `b909188` (`what-hash` written)
- [x] 3 implementation plan
- [x] 4 failing tests (105 fail for the reason in the spec; AC21 passes as a guard)
- [x] 5 implement (tests green: 109 app tests)
- [x] 6 verify (adapter commands green after the seven fixes: 118 app tests; classify on the diff: Critical)
- [x] 6a code gate: data-safety PASS; correctness, a11y, ux, ui, docs-accuracy PASS_WITH_ADVISORIES (`docs/reviews/feat-any-plant-argus-<lens>.md`); seven advisory fixes made after the reports (`docs/reviews/feat-any-plant-argus-triage.md`)
- [x] 7 PR opened: https://github.com/matthewanavale/AgriPedia-AppDev/pull/2
- [ ] 8 CI green (pending: CI runs by hand only; local results are in the PR body)
Stopped at: —. Resume: /convene resume claude/affectionate-turing-dqd47w
