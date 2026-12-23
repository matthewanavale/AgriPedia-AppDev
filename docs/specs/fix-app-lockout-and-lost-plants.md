---
type: fix
class: Critical
surfaces: [app, ui, data, docs]
breaking: false
what-hash:
approved-by:
approved-commit:
atlas-rounds: 0
regression-test: test/app_lockout_test.dart
---

# Spec: Stop the app lockout and the loss of saved plants

- **Date:** 2026-12-23
- **Author:** Sage (advisor), for the repository owner
- **Branch:** `fix/app-lockout-and-lost-plants`, based on `main` @ `fafdea0`

## What & why

This change corrects three bugs that lock users out of the app or lose their
plants. The "Continue" button of the Welcome page is off the screen on small
phones. One damaged stored plant hides all plants, and the next save removes
them. The "test" tab opens an error.

## Terms

- **Stored list:** the string list at the key `crops` in `shared_preferences`.
- **Entry:** one string in the stored list.
- **Damaged entry:** an entry that `CropData.fromJson` cannot read, because it
  throws an exception or an error. All other entries are **good entries**.
- **Damaged-plant note:** the message on the Home page about damaged entries.

## Decisions

| # | Decision | Source |
| --- | --- | --- |
| D1 | A damaged entry stays in the stored list with its text unchanged. The good entries load as normal. | [you] |
| D2 | The Home page shows a damaged-plant note. The note has no button to remove the damaged entry. | [you] |
| D3 | iPhone support is not in this change. The app is for Android only for now. | [you] |
| D4 | All three fixes go in one pull request. | [you] |
| D5 | Each save writes the good entries first, then the damaged entries. The position of a damaged entry in the list can change. | [general] |
| D6 | The rules for a good entry do not change. An entry that loads today also loads after this change. An entry with an unusual sensor ID is not a damaged entry. | [rule] |
| D7 | For one entry, the note says: "1 saved plant could not be loaded. It is still saved on this phone. You can add it again with Add Crop." For more entries, it says: "2 saved plants could not be loaded. They are still saved on this phone. You can add them again with Add Crop." The number is the count of damaged entries. | [doc: docs/UI-GUIDELINES.md] |
| D8 | The note stays while the damaged entry is in storage, also after the user adds the plant again. This follows from D1 and D2. | [you] |
| D9 | The "test" tab is removed. It has no page. The file `lib/test.dart` stays. | [doc: docs/UI-GUIDELINES.md] |
| D10 | On the Welcome page, the picture becomes smaller on a small phone, so that "Continue" shows without a scroll. The page also scrolls when the content does not fit, for example with large text. | [general] |
| D11 | The type is `fix`. The note is the error state of the corrected load. It is not a separate capability. | [doc: docs/UI-GUIDELINES.md] |

## Scope

- In scope:
  - The load, the save, and the clear in `lib/CropManager.dart`.
  - The damaged-plant note on the Home page.
  - The layout of the Welcome page.
  - The "test" tab in `lib/NavigationBar.dart`.
  - The known debt entry for the "test" tab in `docs/UI-GUIDELINES.md`. This
    change removes the entry.
- Out of scope:
  - iPhone: the notification setup, and the camera and location texts.
  - The repair or the removal of a damaged entry.
  - A change to the format of a stored crop.
  - `lib/load_savecrop.dart`. It has the same defect, but no code uses it.
  - `lib/test.dart`. No code uses it.
  - The weather card. It throws an error while it loads, because it reads
    `assets/sunny.json` as an SVG. The repro report records this.
  - The 5 second splash screen, and the colors of the Welcome page.
  - Advice, sensor values, alerts, and the Dashboard.

## Reproduction

The report is `docs/reviews/fix-app-lockout-and-lost-plants-repro.md`. The
file `test/app_lockout_test.dart` has 9 tests, and all 9 fail on `main`.

- **S1, Welcome page.** Fails at 360x640 and 360x780 dp. Does not fail at
  400x900 dp.
- **S2, stored plants.** Fails with a damaged entry between two good entries.
  The tests use JSON that is not complete, and JSON with a missing field. Does
  not fail with good entries only.
- **S3, "test" tab.** Fails on a tap on the fourth tab. The other three tabs
  do not fail.

## Expected vs actual

| Symptom | Expected | Actual |
| --- | --- | --- |
| S1 | The user can always reach "Continue". | The button ends at 811.5 dp, below the screen, and the page does not scroll. |
| S2 | The good plants show, and a save keeps all stored entries. | No plant shows. After the user adds a plant, only that plant is in storage. |
| S3 | Each tab opens a page. | The "test" tab gives a `RangeError`. |

## Root cause

- **S1.** `lib/main.dart:104` puts the content in a `Column` that does not
  scroll. `lib/main.dart:106` gives the picture a fixed height of 580 dp. The
  text and the button need about 232 dp more, so the button ends at 811.5 dp.
- **S2, load.** `lib/CropManager.dart:162` changes all entries in one
  `map(...).toList()`. The first entry that throws stops the statement, and
  `cropList` stays empty. The stack trace in the repro report shows this line.
- **S2, loss.** `lib/CropManager.dart:175-178` writes only `cropList` over the
  stored list. After a failed load, `cropList` is empty, so
  `addCrop` (`lib/CropManager.dart:134`) saves a list with the new plant only.
- **S3.** `lib/NavigationBar.dart` gives three pages to `widgetList` and four
  items to the bar. The fourth item uses index 3, which does not exist.

`lib/load_savecrop.dart` has the same defect as S2, but no code calls it.

## Blast radius

- `loadCrops` has one caller: the Home page, each time that it opens.
- `saveCrops` runs after an add, an edit, a delete, and each sensor reading.
  All of these saves must keep the damaged entries.
- `clearCrops` has no caller in `lib/`. It removes all stored data, and it must
  also remove the damaged entries from memory.
- Notifications use `cropList` after the load. With a damaged entry, they now
  also run for the good plants. Before, the failed load stopped them.
- With three items, `BottomNavigationBar` uses its fixed style. All tab names
  then show at the same time. With four items, only the selected name shows.

## Acceptance criteria (this is "done")

Stored plants:
- [ ] AC1. With one damaged entry between good entries, all good plants load in
  their order, and `loadCrops` gives no error. This is true for text that is not
  JSON, JSON that is not an object, a missing field, and a field of a wrong type.
- [ ] AC2. After an add, an edit, a delete, and a sensor reading, the stored
  list still holds each damaged entry one time, with the same text. A new
  manager then loads the same good plants and the same count of damaged entries.
- [ ] AC3. After repeated and simultaneous loads, the count of damaged entries
  is correct and storage has no copies.
- [ ] AC4. With only damaged entries, the plant list is empty, there is no
  error, and an added plant is saved next to the damaged entries.
- [ ] AC5. A crop that an older version saved, with no `soilNeed`, still loads
  when a damaged entry is in the list.
- [ ] AC6. `clearCrops` removes the damaged entries from storage and from memory.
  A later save does not write them again.

Damaged-plant note:
- [ ] AC7. The note shows on the Home page with the exact words of D7, for one
  entry and for two entries. With no damaged entry, the note does not show.
- [ ] AC8. The note has an icon and text. It is above the plant cards. It fits a
  360x640 dp phone at text scale 1 and 2 with no cut text.
- [ ] AC9. A screen reader reads the note as one unit.

Welcome page:
- [ ] AC10. At 360x640 and 360x780 dp with text scale 1, "Continue" is fully on
  the screen with no scroll.
- [ ] AC11. At 360x640 dp with text scale 2, and at 640x360 dp, the user can
  scroll to "Continue" and tap it. There is no layout error.
- [ ] AC12. At 411x891 dp with text scale 1, the picture keeps its height of
  580 dp.

Tabs:
- [ ] AC13. The tabs are Home, Analysis, and Cropedia. A tap on each tab opens
  its page with no error.

Checks:
- [ ] The regression test fails on the base and passes on the branch.
- [ ] All tests, lint, format check, and build pass, with no new lint message.
- [ ] Human review complete.

## Rollout and rollback

The change ships with the next app build that the owner releases. There is no
flag. To undo it, revert the pull request and build the app again. The format of
the stored list does not change, so an older version reads the good entries as
before. An older version still has the S2 bug: with a damaged entry in the list,
it shows no plants, and its next save removes them. For this reason, a new
fix is safer than a rollback after the release.

## Risks & edge cases

| Risk | Mitigation |
| --- | --- |
| A save path does not include the damaged entries. | All saves use `saveCrops`. AC2 tests each path. |
| A decode problem throws an `Error`, not an `Exception`. | The load catches both. AC1 tests a missing field, which throws a `TypeError`. |
| The user adds the same sensor again, and storage holds two entries for it. | This is accepted. The damaged entry stays and does not show as a plant (D8). |
| The value at `crops` is not a string list. | Not in this change. The app writes only a string list to this key. |
| Plants that this bug already removed. | The app cannot bring them back. |
| The log shows private text from a damaged entry. | The app logs only the count of damaged entries and the error type. |

## Test plan

- **Unit:** the load, the save, and the clear in `test/crop_manager_test.dart`,
  with mock storage and the fake sensor source.
- **Widget:** the note in `test/home_page_test.dart`. The Welcome page and the
  tabs in `test/app_lockout_test.dart`.
- **Manual check before deploy:** open the app on a small Android phone, tap
  "Continue", and tap each tab. Check that the plants from the old version show
  after the update.

## Council status
- [x] 1 branch
- [x] 2 spec
- [ ] 2a spec gate, round 1: <verdict> (`docs/reviews/fix-app-lockout-and-lost-plants-atlas-r1.md`)
- [ ] 2a human approval: <name>, <date>, reviewed commit `<sha>` (`what-hash` written)
- [ ] 3 implementation plan
- [ ] 4 failing tests (fail confirmed for the spec's reason)
- [ ] 5 implement (tests green)
- [ ] 6 verify (adapter commands green; classify on the diff)
- [ ] 6a code gate: <lenses> (`docs/reviews/fix-app-lockout-and-lost-plants-argus-<lens>.md`)
- [ ] 7 PR opened: <url>
- [ ] 8 CI green
Stopped at: spec draft, before the spec gate. Resume: /convene resume fix/app-lockout-and-lost-plants
