---
type: feat
class: Critical
surfaces: [app, ui, data, docs]
breaking: false
what-hash:
approved-by:
approved-commit:
atlas-rounds: 0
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
| D13 | The app reads the scanned sensor ID from Firebase one time, not as a stream. Today the stream stays open, closes screens later, and can add a deleted crop again. | [code: lib/AddCrop.dart:67] |
| D14 | The new screens use the Inter font, which is in the app. The design uses Bricolage Grotesque for titles. That font comes with the full redesign. | [doc: docs/UI-GUIDELINES.md] |
| D15 | The new screens store the date as `MM/DD/YYYY`, the format that the app asks for today. | [code: lib/AnalysisPage.dart:293] |

## Scope

- In scope:
  - The step after a successful scan, and the Edit screen.
  - The `soilNeed` key in stored crops.
  - Soil results and soil advice for each crop on the Home page.
  - The leaf icon in place of the tomato and chili pictures on the Home page
    and the Analysis page.
  - Removal of code that this change makes useless: `lib/SelectCrop.dart` (no
    code uses it), `getPlantCondition`, and the empty tomato and chili fields.
- Out of scope:
  - Photos, manual entry of the sensor code, and the 7-day chart.
  - The rest of the redesign, and the scanner layout.
  - Temperature, humidity, and light: ranges, words, and missing values.
  - Notifications. Soil notifications do not fire today, because the code
    looks for "High" and "Low" and the status text uses small letters. They
    must not start to fire because of this change.
  - The raw soil number on the Dashboard page.
  - The growing guides.

## Soil results

`low` and `high` are the limits of the good range. `p` is the soil percent
from D9. The first row that matches wins.

| Condition | Soil result | Advice |
| --- | --- | --- |
| No valid number | No reading yet | Check that the sensor is on. |
| `p < low - 10` | Too dry | Water now. |
| `p < low` | A little dry | Water lightly. |
| `p <= high` | Good | No need to water. |
| `p <= high + 10` | A little wet | Wait before you water again. |
| `p > high + 10` | Too wet | Stop watering. Let the soil drain. |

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
- [ ] AC3. The values `''`, `'N/A'`, and `'abc'` give "No reading yet". The
  value `'500.5'` gives a result for 50%.

Stored data:
- [ ] AC4. A crop saved by an older version (the seven keys of today, no
  `soilNeed`) loads with all its values and `soilNeed` = `damp`.
- [ ] AC5. An unknown or null `soilNeed` loads as `damp`, and the app does not
  crash.
- [ ] AC6. A crop with `dry` or `wet` keeps its value after a save and a load,
  and after a new sensor reading arrives.

Add:
- [ ] AC7. A scan of a sensor that has data opens the Add screen. No crop is
  stored before the user presses "Save crop".
- [ ] AC8. "Save crop" stores the sensor ID, the name, the date, and the soil
  need. The user goes back to the Home page, and the crop shows there.
- [ ] AC9. The new crop shows readings without an app restart.
- [ ] AC10. The back button on the Add screen stores nothing.
- [ ] AC11. A sensor that the user already has, a sensor with no data, a code
  that is empty or not a valid Firebase key, a failed read, and a read that
  takes more than 10 seconds each show a message. The app does not crash.
- [ ] AC12. More scans of the same code during a check open only one screen.

Edit:
- [ ] AC13. The Edit screen opens with the values of that crop. A save with no
  change keeps every value.
- [ ] AC14. A stored date that the app cannot read shows as it is stored. The
  app keeps it until the user picks a new date.
- [ ] AC15. The back button on the Edit screen changes nothing.

Both screens:
- [ ] AC16. An empty name, or a name of only spaces, shows "Type a name for
  this plant" next to the field and does not save. The app removes spaces at
  the ends. The limit is 40 characters.
- [ ] AC17. On the Add screen, "Keep it damp" is selected and the date is
  today. The user cannot pick a future date.

Home and Analysis pages:
- [ ] AC18. Two crops with the same soil value and different soil needs show
  different soil results.
- [ ] AC19. The word "Condition" does not show. The soil result shows with an
  icon and words.
- [ ] AC20. Each crop shows the leaf icon, for every sensor ID.
- [ ] AC21. This change causes no soil notification.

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
- **States:** loading: "Checking the sensor" after a scan. Error: the messages
  of AC11 and AC16. Success: the crop shows in the list. Empty: not
  applicable, because the form always has fields.
- **Accessibility:** each field has a visible label. Touch targets are at least
  48 dp. Text contrast is at least 4.5:1. The selected choice shows a radio
  mark, not color alone. A screen reader announces the error text.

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
| The current Firebase listeners can run more than one time for a crop. | This change must not add more listeners for a crop that has one. The older problem stays out of scope. |

## Test plan

- Unit: soil results for each soil need and limit; `CropData` load and save
  with old, new, and unknown values; the date read and write.
- Widget: the Add and Edit screens, with a fake sensor lookup; the soil card
  and the crop card on the Home page.
- Manual check before deploy: the release gate; one scan with a real sensor on
  Android; an update over an installed older version that has saved crops.

## Cost analysis

- **Effort:** medium. The change has two screens, one stored key, and one logic
  file.
- **Cost of NOT doing it:** users who grow other plants get wrong advice.
- **Patch vs refactor vs revamp:** a patch of the current pop-up is faster, but
  the redesign replaces it. A full revamp is too large for one review. This
  spec does the two screens and the soil logic only.

## Council status
- [x] 1 branch
- [x] 2 spec
- [ ] 2a spec gate, round 1: pending (`docs/reviews/feat-any-plant-atlas-r1.md`)
- [ ] 2a human approval: pending (`what-hash` not written)
- [ ] 3 implementation plan
- [ ] 4 failing tests (fail confirmed for the spec's reason)
- [ ] 5 implement (tests green)
- [ ] 6 verify (adapter commands green; classify on the diff)
- [ ] 6a code gate: pending (`docs/reviews/feat-any-plant-argus-<lens>.md`)
- [ ] 7 PR opened: pending
- [ ] 8 CI green (CI runs by hand only; local results go in the PR body)
Stopped at: 2a, before Atlas. Resume: /convene resume claude/affectionate-turing-dqd47w
