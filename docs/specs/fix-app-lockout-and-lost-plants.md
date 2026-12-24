---
type: fix
class: Critical
surfaces: [app, ui, data, docs]
breaking: false
what-hash: sha256:120a9e732e603ad5e810d1d222cd3a36685d558498be5732eab1f1665b5bb1cd
approved-by: matthewanavale
approved-commit: ac6b2c2210bc22fbeb2e7f4b201fd77cca734e1a
atlas-rounds: 1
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
| D10 | On the Welcome page, the picture becomes smaller on a small phone, so that "Continue" shows without a scroll. The picture uses the free height that the text and the button leave, but not less than 200 dp and not more than 580 dp. The page scrolls when the content does not fit, for example with large text. (A4) | [you] |
| D11 | The type is `fix`, because question 7 of the type rules in `.claude/skills/convene/SKILL.md` is the first "yes". The note is the error state of the corrected load, which item 9 of `docs/UI-GUIDELINES.md` asks for. It is not a separate capability. (A8) | [rule] |
| D12 | With only damaged entries, the note shows above the usual "No Crops Found" and "No Tasks Available" texts. These texts do not change. (A3) | [you] |
| D13 | A screen reader announces the note when it appears. The announcement can repeat each time that the Home page opens. (A7) | [you] |
| D14 | The log lines of `lib/CropManager.dart` and `lib/HomePage.dart` do not contain the text of a stored entry. This includes good entries and damaged entries. The log can contain counts, sensor IDs, and error types. (A1) | [you] |
| D15 | Two damaged entries with the same text are two entries. The app keeps both. (A2) | [you] |

Errata:

- E1: D14 said "the app log", but the scope has only two files. D14 now names
  these files. `lib/Dashboard.dart:177` also logs a stored plant. That line
  stays for the Dashboard phase. [you]

## Scope

- In scope:
  - The load, the save, and the clear in `lib/CropManager.dart`.
  - The log lines that print stored plants, in `lib/CropManager.dart` and
    `lib/HomePage.dart` (D14).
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

- **S1.** `lib/main.dart:98` puts the content in a `Column` that does not
  scroll. `lib/main.dart:100` gives the picture a fixed height of 580 dp. The
  text and the button need about 232 dp more, so the button ends at 811.5 dp.
- **S2, load.** `lib/CropManager.dart:162` changes all entries in one
  `map(...).toList()`. The first entry that throws stops the statement, and
  `cropList` stays empty. The stack trace in the repro report shows this line.
- **S2, loss.** `lib/CropManager.dart:175-178` writes only `cropList` over the
  stored list. After a failed load, `cropList` is empty, so
  `addCrop` (`lib/CropManager.dart:134`) saves a list with the new plant only.
- **S3.** `lib/NavigationBar.dart:30-34` gives three pages to `widgetList`. The
  bar has a fourth item at `lib/NavigationBar.dart:73-76`. A tap on it sets the
  index to 3, and `lib/NavigationBar.dart:47` reads `widgetList[3]`, which does
  not exist.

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
  list still holds all damaged entries, with the same text and the same number.
  This is also true for two damaged entries with the same text. A new manager then loads the same good plants and the same count of damaged entries.
- [ ] AC3. After repeated and simultaneous loads, the count of damaged entries in memory
  and the number of damaged entries in storage do not change.
- [ ] AC4. With only damaged entries, the plant list is empty, there is no
  error, and an added plant is saved next to the damaged entries.
- [ ] AC5. A crop that an older version saved, with no `soilNeed`, still loads
  when a damaged entry is in the list.
- [ ] AC6. `clearCrops` removes the damaged entries from storage and from memory.
  A later save does not write them again.
- [ ] AC14. After a load, an add, a sensor reading, and a view of the Home page,
  the log does not contain the name of a stored plant or the text of a damaged
  entry (D14).

Damaged-plant note:
- [ ] AC7. The note shows on the Home page with the exact words of D7, for one
  entry and for two entries. With no damaged entry, the note does not show.
- [ ] AC8. The note has an icon and text. It is above the plant cards. It fits a
  360x640 dp phone at text scale 1 and 2 with no cut text.
- [ ] AC9. A screen reader reads the note as one unit, and announces it when it
  appears.
- [ ] AC15. With only damaged entries, the note shows above "No Crops Found" and
  "No Tasks Available" (D12).

Welcome page:
- [ ] AC10. At 360x640 and 360x780 dp with text scale 1, "Continue" is fully on
  the screen with no scroll.
- [ ] AC11. At 360x640 dp with text scale 2, and at 640x360 dp, the user can
  scroll to "Continue" and tap it. There is no layout error.
- [ ] AC12. At 411x891 dp with text scale 1, the picture keeps its height of
  580 dp. At 640x360 dp, its height is 200 dp.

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
| The log shows private text from a damaged entry. | D14 removes stored text from the log lines of the two files, also the text that a `FormatException` includes. AC14 tests this. |

## Test plan

- **Unit:** the load, the save, and the clear in `test/crop_manager_test.dart`,
  with mock storage and the fake sensor source.
- **Widget:** the note in `test/home_page_test.dart`. The Welcome page and the
  tabs in `test/app_lockout_test.dart`. The tab test checks the page type that
  each tab opens. (A6)
- **Manual check before deploy:** open the app on a small Android phone, tap
  "Continue", and tap each tab. Check that the plants from the old version show
  after the update.

## Implementation plan

### Design (user-facing changes only)

Checked against `docs/UI-GUIDELINES.md`.

- **Damaged-plant note.** It is the first item of the Home page, above the
  plant cards. It copies the look of the existing cards in
  `lib/widgets/crop_cards.dart`: white, round corners, Inter font, dark text.
  It has a warning icon and text, so color is not the only signal (item 5). The
  text size is 14, and the text wraps. The width follows the other Home cards.
- **States (item 9).** Loading: no note, as today. Empty: the usual texts.
  Damaged entries: the note, above the cards or the usual texts. Success: no
  note.
- **Announcement.** One `Semantics` container with `liveRegion: true`, the same
  as the scan messages in `lib/AddCrop.dart`.
- **Welcome page.** The words, colors, and spaces stay. The page gets 24 dp of
  space below the button, plus the bottom system inset, so that the button does
  not touch the edge of a small phone.
- **Tabs.** Three items. The style and the colors stay.

### Changes, in order

1. `test/crop_manager_test.dart` — modify — tests for AC1 to AC6 and AC14.
   Capture the log output in the test zone.
2. `test/home_page_test.dart` — modify — tests for AC7, AC8, AC9, AC14, and AC15.
3. `test/app_lockout_test.dart` — modify — tests for AC10 to AC13. Keep the
   existing assertions.
4. `lib/CropManager.dart` — modify:
   - Add a private list with the text of the damaged entries, and a public
     `damagedCount` getter.
   - `loadCrops` reads each entry in its own `try`, and catches exceptions and
     errors. It sets the good list and the damaged list together, with no
     `await` between them.
   - `saveCrops` writes the good entries, then the damaged entries.
   - `clearCrops` also clears the damaged list.
   - The log lines print counts, sensor IDs, and error types only. Remove
     `logCropData`, which prints stored plants and has no caller.
5. `lib/widgets/crop_cards.dart` — modify — add the `DamagedPlantNote` widget. It
   gets the count.
6. `lib/HomePage.dart` — modify — show the note when `damagedCount` is more than
   0. Remove the log line that prints the plants.
7. `lib/main.dart` — modify — `MyWelcomePage` only. Put the content in a scroll
   view that is at least as high as the screen. The picture takes the free
   height, from 200 to 580 dp. The natural height of the picture must not make
   the page scroll.
8. `lib/NavigationBar.dart` — modify — remove the "test" item.
9. `docs/UI-GUIDELINES.md` — modify — remove the known debt entry for the "test"
   tab.

### Flow

1. The Home page opens and calls `loadCrops`.
2. The manager divides the stored list into good entries and damaged entries.
3. The manager notifies the page. The page shows the plants, and the note if the
   count is more than 0.
4. An add, an edit, a delete, or a reading calls `saveCrops`. It writes both
   lists back.

### Changes after the code gate

- `lib/main.dart`: the picture fills the width on a small phone, and the title is
  in the center (G-UI-1, G-UI-2). [you]
- `lib/NavigationBar.dart` and `assets/Home-grey.svg`: darker gray for the tabs
  that are not selected (G-A11Y-2). [you]
- `docs/UI-GUIDELINES.md`: a known debt entry for the Welcome page contrast.

### Out of plan

- All items in "Out of scope".
- The unused imports and the older lint messages in the changed files.

## Council status
- [x] 1 branch
- [x] 2 spec
- [x] 2a spec gate, round 1: READY (`docs/reviews/fix-app-lockout-and-lost-plants-atlas-r1.md`)
- [x] 2a human approval: matthewanavale, 2026-12-24, reviewed commit `ac6b2c2` (`what-hash` written)
- [x] 2a erratum E1 approved: matthewanavale, 2026-12-24
- [x] 3 implementation plan
- [x] 4 failing tests (fail confirmed for the spec's reason)
- [x] 5 implement (tests green)
- [x] 6 verify (adapter commands green; classify on the diff)
- [x] 6a code gate: data-safety, correctness, a11y, ux, ui, docs-accuracy (`docs/reviews/fix-app-lockout-and-lost-plants-argus-<lens>.md`)
- [x] 7 PR opened: https://github.com/matthewanavale/AgriPedia-AppDev/pull/3
- [ ] 8 CI green (CI is off. The local results are in the PR body)
Stopped at: —. Resume: /convene resume fix/app-lockout-and-lost-plants
