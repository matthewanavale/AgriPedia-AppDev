---
type: fix
class: Critical
surfaces: [app, ui, docs]
breaking: false
what-hash: sha256:23a2d8676fb25b94eaa66f08558df93dea9c1b334b52fa7b4e9087b2f7cd5577
approved-by: matthewanavale
approved-commit: 9edc181c38bb02eafecb1f8eae56d90a9354d75b
atlas-rounds: 1
regression-test: test/sensor_advice_test.dart
---

# Spec: Correct the advice for missing readings, decimals, and light

- **Date:** 2026-12-24
- **Author:** Sage (advisor), for the repository owner
- **Branch:** `fix/wrong-sensor-advice`, based on `main` @ `77fb250`

## What & why

This change corrects three bugs in the temperature, humidity, and light advice
on the Home page. A missing reading counts as 0. A reading with decimals also
counts as 0. A light reading from 201 to 279 shows as "very high". In all three
cases, the user gets advice that does not agree with the plant.

This is the first of three pull requests of Phase 2. The second is about the
date order and the age of a reading. The third is about alerts.

## Terms

- **Reading:** one stored text value of a plant: temperature, humidity, or
  light.
- **Valid reading:** a text that is a finite number, for example `25`, `25.5`,
  or `0`.
- **Missing reading:** all other texts, for example `''`, `'N/A'`, `'null'`,
  `'nan'`, `'NaN'`, `'Infinity'`, and `'abc'`.
- **Task card:** the card on the Home page that shows one status and one task.

## Decisions

| # | Decision | Source |
| --- | --- | --- |
| D1 | For a missing reading, the task card says "No reading yet" and "Check that the sensor is on." These are the words of the soil card. | [you] |
| D2 | The app rounds a valid reading to the nearest whole number, and then finds the advice. A half rounds away from zero, thus 26.5 becomes 27. The soil percent uses the same rule. | [you] |
| D3 | A light reading from 201 to 279 shows "Light intensity is moderate." and "Maintain current lighting level." These are the words for 151 to 200. | [you] |
| D4 | For a missing reading, the status line of the task card names the measurement: "Temperature: No reading yet", "Humidity: No reading yet", or "Light: No reading yet". The plant name stays on the line above it. The word "Status" does not tell the user which reading is missing. The soil card already uses "Soil:". | [code: lib/HomePage.dart:328] |
| D5 | For a missing reading, the task card shows the question mark icon of the soil card. | [doc: docs/UI-GUIDELINES.md] |
| D6 | For a valid reading, the task card keeps its layout and its words, except for D2 and D3. | [general] |
| D7 | The alert check skips a missing reading. The alert check and the task cards use the same tested rule to change a text to a number. A test of the skip itself comes with the alerts pull request, because no alert can fire today. (A2) | [you] |
| D9 | Alerts do not start to fire because of this change. | [doc: docs/specs/feat-any-plant.md] |
| D8 | A reading of 0 is a valid reading. The app cannot see the difference between a real 0 and a sensor fault that sends 0. This is an accepted risk, the same as for soil. | [doc: docs/specs/feat-any-plant.md] |

## Scope

- In scope:
  - The change from a stored text to a number, for temperature, humidity, and
    light, in `lib/FuzzyLogic.dart` and `lib/HomePage.dart`.
  - The light status and the light advice from 201 to 279.
  - The three task cards for a missing reading.
- Out of scope:
  - All other limits and words of the temperature, humidity, and light advice.
  - The soil advice.
  - The date order, the age of a reading, and working alerts. They are the
    next pull requests.
  - The format of a stored plant, and the Firebase paths.
  - The Dashboard page. It shows the raw values, and it stays as it is.
  - The task card for a valid reading keeps the word "Status".

## Reproduction

The report is `docs/reviews/fix-wrong-sensor-advice-repro.md`. The file
`test/sensor_advice_test.dart` has 20 tests. On `main`, 13 fail for the reason
in the symptoms, and 7 control tests pass.

- **S1, missing reading.** Fails with `''` and `'N/A'` for temperature,
  humidity, and light. A new plant has `''` for each reading.
- **S2, decimals.** Fails with temperature 25.5, humidity 60.5, and light 300.5,
  and with a live reading that has decimals.
- **S3, light.** Fails with 201, 240, and 279. Does not fail with 200 and 280.
- A real 0 gets the same advice as the failing cases of S1 and S2. This shows
  that the app reads them as 0.
- The sensor firmware is not in this repository. We do not know if the sensor
  sends decimals.

## Expected vs actual

| Symptom | Expected | Actual |
| --- | --- | --- |
| S1, missing reading | "No reading yet" and "Check that the sensor is on." | The advice for 0, for example "Move the plant to a warmer location." |
| S2, decimals, for example temperature 25.5 | The advice for 26: "Temperature is optimal." | The advice for 0. |
| S3, light 201 to 279 | "Light intensity is moderate." and "Maintain current lighting level." | "Light intensity is very high." and "Move the plants to a shaded area." |

## Root cause

- **S1 and S2.** `lib/HomePage.dart:298`, `:307`, and `:316` use
  `int.tryParse(...) ?? 0`. `int.tryParse` gives null for a text that is not a
  whole number, thus also for `25.5`. The code then uses 0.
- **S3.** In `getLightRecommendation` and `getLightStatus` in
  `lib/FuzzyLogic.dart`, one condition ends at 200 and the next condition
  starts at 280. A number between them goes to the last `else`, which is for
  numbers above 450.
- **Other call sites.** `_checkConditions` has the S1 and S2 defect at
  `lib/HomePage.dart:48`, `:63`, and `:78`. It has no effect today, because the
  alerts never fire. This change corrects it too (D7). The temperature and
  humidity functions have no gap between their limits.

## Blast radius

- Only `lib/HomePage.dart` uses the six temperature, humidity, and light
  functions of `lib/FuzzyLogic.dart`.
- No stored data changes. A stored plant loads and saves as before.
- If the sensor sends decimals, its users see different advice after the
  update, because the old advice was for 0.

## Acceptance criteria (this is "done")

- [ ] AC1. For each of temperature, humidity, and light, the texts `''`,
  `'N/A'`, `'null'`, `'nan'`, `'NaN'`, `'Infinity'`, and `'abc'` give a task card with the words of
  D1 and D4 and the icon of D5. The card shows no other advice.
- [ ] AC2. With one missing reading, the other cards of the same plant show
  their usual advice.
- [ ] AC3. The temperatures `25.5`, `26.4`, and `26.5` give the advice for 26,
  26, and 27. The humidities `49.4` and `49.5` give the advice for 49 and 50.
  The light readings `350.4` and `350.5` give the advice for 350 and 351.
- [ ] AC4. The reading `0` gives the advice for 0. A temperature of `-1.5`
  gives the advice for a temperature below 10.
- [ ] AC5. The light readings 151, 200, 201, 240, and 279 give the words of D3.
- [ ] AC6. The light readings 150, 280, 350, 351, 450, and 451 give the same
  words as before.
- [ ] AC7. When a reading arrives from the sensor, a card with "No reading yet"
  changes to the usual advice with no app restart.
- [ ] AC8. A load of plants with missing readings, with decimals, and with light
  from 201 to 279 sends no alert. This is a guard for D9. It does not prove the
  skip of D7.
- [ ] AC9. The task cards for missing readings fit a 360x640 dp phone at text
  scale 1 and 2, with no cut text. A screen reader reads each card as one unit.
- [ ] The regression test fails on the base and passes on the branch.
- [ ] All tests, lint, format check, and build pass. `flutter analyze
  --no-fatal-infos --no-fatal-warnings` shows no more than 93 messages. This is
  the number that the command gives on `77fb250`.
- [ ] Human review complete.

## Rollout and rollback

The change ships with the next app build that the owner releases. There is no
flag. To undo it, revert the pull request and build the app again. No stored
data changes, so a rollback loses no data.

## Risks & edge cases

| Risk | Mitigation |
| --- | --- |
| The light advice for 201 to 279 is wrong for some plants. | The owner approved the words (D3). They ask the user to change nothing. |
| A sensor fault sends 0 or another false number. | Accepted (D8). |
| A new plant shows four cards with "No reading yet" until the first reading. | This is correct. Each card names its measurement (D4). |
| A sensor is on, but its reading has no temperature, humidity, or light. The card then says "Check that the sensor is on.", also when an earlier value was valid. | Accepted. The words are not exact for this case, but the app does not give false advice. (A3) |
| A decimal near a limit gives the advice of the next band. | D2 sets the rule. AC3 tests both sides. |

## Test plan

- **Unit:** the number rule and the light limits in
  `test/fuzzy_logic_test.dart` (AC3 to AC6).
- **Widget:** the task cards in `test/sensor_advice_test.dart`, with mock storage, the fake sensor
  source, the fake `notify`, and the fake weather card (AC1, AC2, AC7 to AC9).
- **Manual check before deploy:** add a plant while its sensor is off, and read
  its cards. Then turn the sensor on, and check that the cards change.

## Implementation plan

### Design (user-facing changes only)

- **Analog:** the soil task card (`getTaskSoil` in `lib/HomePage.dart`). The
  three cards use its words, its icon, and its label for a missing reading.
- **Checklist:** `docs/UI-GUIDELINES.md` items 1, 5, 8, 9, 11, and 12 apply.
- **States:** empty: "No reading yet". Success: the usual advice. Loading and
  error do not change.

### Changes, in order

1. `lib/FuzzyLogic.dart` — modify.
   - Add `static int? wholeReading(String raw)`. It uses `double.tryParse`. It
     gives null if the value is null or not finite. Otherwise it gives
     `value.round()`.
   - In `getLightRecommendation` and `getLightStatus`, change the limit of the
     moderate band from `<= 200` to `< 280`. No other limit changes.
   - `soilPercent` does not change.
2. `lib/HomePage.dart` — modify.
   - `getTaskTemp`, `getTaskHumid`, and `getTaskLight` use `wholeReading`. For
     null, they show a `CropTaskCard` with the label "Temperature", "Humidity",
     or "Light", and the words and the icon of `SoilResult.noReading`. One
     private function makes this card for all three.
   - `_checkConditions` uses `wholeReading`. It skips a null value and still
     checks the other values of the plant.
3. `test/fuzzy_logic_test.dart` — modify. Add AC3 to AC6, and the texts of AC1
   for `wholeReading`.
4. `test/sensor_advice_test.dart` — modify. Keep the 20 tests. Add AC1, AC2, and
   AC7 to AC9.

`lib/widgets/crop_cards.dart` does not change.

### Tests step

- In the tests step, Crew also adds `wholeReading` to `lib/FuzzyLogic.dart` with
  the behavior of today: `int.tryParse(raw) ?? 0`. The tests then compile, and
  they fail for the reason in the spec.
- Each new test name starts with its criterion, for example "AC1: ...".
- The reading `0` of AC4, AC6, and AC8 can pass before the fix. They are
  guards.

### Flow

Stored text → `wholeReading` → null: the "No reading yet" card. A number: the
usual status and advice.

### Out of plan

- The spec section "Scope" lists what is out of scope.
- No new package. No change to the stored format or to the platform projects.

## Council status
- [x] 1 branch
- [x] 2 spec
- [x] 2a spec gate, round 1: READY, 4 minor findings fixed (`docs/reviews/fix-wrong-sensor-advice-atlas-r1.md`)
- [x] 2a human approval: matthewanavale, 2026-12-24, reviewed commit `9edc181` (`what-hash` written)
- [x] 3 implementation plan
- [x] 4 failing tests (59 fail for the reason in the spec: 13 repro tests and 46 new; 184 pass)
- [x] 5 implement (tests green: 244 app tests after the code gate)
- [x] 6 verify (adapter commands green; classify on the diff: Critical)
- [x] 6a code gate: ui PASS; correctness, a11y, ux, docs-accuracy PASS_WITH_ADVISORIES (`docs/reviews/fix-wrong-sensor-advice-argus-<lens>.md`)
- [x] 7 PR opened: https://github.com/matthewanavale/AgriPedia-AppDev/pull/4
- [ ] 8 CI green (CI is off. The local results go in the PR body)
Stopped at: —. Resume: /convene resume fix/wrong-sensor-advice
