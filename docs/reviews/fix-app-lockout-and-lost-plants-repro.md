# Crew (builder) report — app lockout and lost plants (repro)

- **Date:** 2026-12-23
- **Branch / last commit:** `fix/app-lockout-and-lost-plants` @ `61d4652`
- **Prompt:** `.claude/agents/council-crew.md`, `MODE: repro`

**Status:** REPRODUCED

## Symptom (as reported)

> Three symptoms, all in one regression test file, test/app_lockout_test.dart (one or more named tests per symptom):
> S1. On a phone screen of 360x640 or 360x780 dp, the "Continue" button of the Welcome page is off the screen and cannot be reached, because the page does not scroll.
> S2. When one entry in the stored "crops" list is damaged, no plant shows after a cold start of the app. If the user then adds a plant, the plants that were stored before are gone from storage.
> S3. The bottom navigation bar has a fourth tab, "test". A tap on it breaks the screen.

## Hypotheses

| # | Hypothesis | Test | Result (run 1 / run 2) |
| --- | --- | --- | --- |
| H1 | Fixed-height content in a `Column` with no scroll is taller than the phone | `S1: the user can reach "Continue" at 360x640 dp` and `360x780 dp` | fail / fail |
| H2 | One decode error stops the load of the whole list | `S2: the good plants load (...)`, both kinds; `S2: the Home page shows ...` | fail / fail |
| H3 | The next save writes the empty list plus the new plant over the stored list | `S2: a new plant does not remove the stored plants (...)`, both kinds | fail / fail |
| H4 | The bar has more items than the page list | `S3: the tabs are ...`; `S3: a tap on each tab ...` | fail / fail |

## Failing test

- **File:** `test/app_lockout_test.dart` (no production code changed)
- **Command:** `flutter test test/app_lockout_test.dart`
- **Fails for the symptom's reason:** yes, all 9 tests.

```text
S1: Expected: a value less than or equal to <640.0>  Actual: <811.5>
    "Continue" is below the bottom of the screen
S2: Expected: ['s1', 's3']  Actual: []   load error: FormatException: Unterminated string (at character 27)
    #6 new CropData.fromJson (CropData.dart:58)
    #7 CropDataManager.loadCrops.<anonymous closure> (CropManager.dart:162)
    #15 Home._loadCrops (HomePage.dart:127)
S2: storage after addCrop: [{"devID":"s4","name":"Okra",...}]  (s1, s3, and the damaged entry are gone)
S3: RangeError (index): Invalid value: Not in inclusive range 0..2: 3   tab "test"
```

## Evidence

- **Inputs that trigger the bug:**
  - S1: 360x640 and 360x780 dp at text scale 1. The button ends at 811.5 dp.
  - S2: three stored entries with the middle one damaged, either truncated JSON or `{"devID":"s2","name":"Sili"}`.
  - S3: a tap on the fourth tab.
- **Inputs that do not** (temporary probes in a scratch copy):
  - S1: at 400x900 dp, "Continue" can be tapped and there is no layout error.
  - S2: a list with no damaged entry loads, and an added plant is saved after the stored ones.
  - S3: with the fourth tab removed, taps on the three other tabs gave no error.
- **Environment:** Linux, Flutter 3.16.9, Dart 3.2.6, widget tests. No device or emulator was used.
- **Test fakes:** `FakeSensorSource` and mock `SharedPreferences`. S3 mocks the
  geolocator channel so that it never answers. S3 also replaces
  `assets/sunny.json` with a small SVG (see the side finding).

## Suspect code (unproven)

- `lib/main.dart:93-151` — suspect, unproven. A `Column` with a 580 dp high SVG and no scroll view.
- `lib/CropManager.dart:162` — suspect, unproven. One `map(...).toList()` with no error handling per entry.
- `lib/CropManager.dart:175-178` — suspect, unproven. `saveCrops` replaces the stored list with what is in memory.
- `lib/HomePage.dart:125-128` — suspect, unproven. Nothing handles an error from `loadCrops`.
- `lib/NavigationBar.dart:30-34` and `:80-83` — suspect, unproven. Three pages but four bar items.
- `lib/load_savecrop.dart:12-20` — same decode pattern. A search found no caller.

## Side finding, outside the three symptoms

`lib/WeatherPage.dart:37` returns `assets/sunny.json`, and the weather card
loads it with `SvgPicture.asset`. While the weather is loading, this throws a
`StateError`. The S3 tests work around it so that they fail only for S3.
