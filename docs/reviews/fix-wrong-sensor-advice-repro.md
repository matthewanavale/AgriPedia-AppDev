# Crew (builder) report — wrong sensor advice on the Home page (repro)

- **Date:** 2026-12-24
- **Branch / last commit:** `fix/wrong-sensor-advice` @ `66e447d`
- **Prompt:** `.claude/agents/council-crew.md`, `MODE: repro`

**Status:** REPRODUCED (all three symptoms)

I did not write the report file. `/convene` saves this text as `docs/reviews/fix-wrong-sensor-advice-repro.md`. Nothing is pushed.

## Symptom (as reported)

> On the Home page: (1) a plant with no temperature, humidity or light reading gets advice as if the reading were 0, for example "Move the plant to a warmer location."; (2) a reading with decimals, for example 25.5, gets the same advice as 0; (3) a light reading from 201 to 279 shows "Light intensity is very high." and "Move the plants to a shaded area."

## Hypotheses

| # | Hypothesis | Test (`test/sensor_advice_test.dart`) | Result (run 1 / run 2) |
| --- | --- | --- | --- |
| H1 | An empty or `N/A` value is read as 0 | `symptom 1` group, 6 tests (temperature, humidity, light, each with `""` and `"N/A"`) | fail / fail |
| H2 | A decimal text is read as 0 | `symptom 2` group, 3 stored values (25.5, 60.5, 300.5) | fail / fail |
| H3 | A live reading with decimals reaches the page as 0 | `symptom 2 ... a live reading with decimals` | fail / fail |
| H4 | The light bands have no branch for 201 to 279 | `symptom 3` group, light 201, 240, 279 | fail / fail |

## Failing test

- **File:** `test/sensor_advice_test.dart` (new; no production code changed)
- **Command:** `flutter test test/sensor_advice_test.dart`
- **Fails for the symptom's reason:** yes. 13 tests fail and 7 control tests pass, the same in both runs. Each failure finds the wrong card text on the Home page.

```text
Expected: no matching candidates
  Actual: <Found 1 widget with text containing Temperature is below 10°C.:
    [Text("Status: Temperature is below 10°C.")]>
#4  main.expectNotShown (test/sensor_advice_test.dart:63:7)

humidity "", "N/A", 60.5  -> found "Humidity is below 50%."
light "", "N/A", 300.5    -> found "Light intensity is low."
light 201, 240, 279       -> found "Light intensity is very high."
+7 -13: Some tests failed.
```

## Tests

| Test | Before change | After change |
|---|---|---|
| 13 reproduction tests | fail | not applicable (repro mode) |
| 7 controls | pass | not applicable |

## Verify commands

| Command | Result |
|---|---|
| `flutter test test/sensor_advice_test.dart` (twice) | 7 pass, 13 fail, as intended |
| `flutter analyze --no-fatal-infos --no-fatal-warnings test/sensor_advice_test.dart` | no issues |
| `dart format test/sensor_advice_test.dart` | 0 changed |

I did not run the full suite, `tests/council.sh`, or the build. The branch now has intended failures.

## Evidence

- **Inputs that trigger the bug:** `""` (the value of a new crop, `lib/CropFormPage.dart:118-120`), `"N/A"` (a live reading without the key), 25.5, 60.5, 300.5, and light 201, 240, 279.
- **Inputs that do not:** temperature 25, humidity 60, light 300; light 200 and 280 are not "very high"; light 451 is "very high". A real 0 gets the advice for 0, which proves that the failing cases read as 0.
- **Environment:** Linux, Flutter 3.16.9, Dart 3.2.6, widget tests with `FakeSensorSource` and mock `SharedPreferences`.

The tests check only which advice must not show. They do not choose the words for a missing reading, or the correct band for 201 to 279. The fix spec must decide both.

## Suspect code (unproven)

- `lib/HomePage.dart:298`, `:307`, `:316` — suspect, unproven. `int.tryParse(...) ?? 0` for the three task cards.
- `lib/HomePage.dart:48`, `:63`, `:78` — suspect, unproven. The same parse in `_checkConditions` (notifications).
- `lib/FuzzyLogic.dart:92-119` — suspect, unproven. No branch of `getLightRecommendation` or `getLightStatus` covers 201 to 279, so these values go to the last `else`.

## For Sage (outside the symptom)

- **Notifications:** `lib/HomePage.dart:51-86` looks for "High" and "Low", but the status texts use "high" and "low". So these alerts probably never fire (I did not test this; `docs/specs/feat-any-plant.md` says the same about soil). A fix that changes the status words or the parse can make alerts start to fire. The spec should say if that is wanted.
- **Gate class:** `lib/FuzzyLogic.dart` is on the ask-first list, so a change to it is Critical. The light thresholds need a human decision.
- **Sensor format:** the firmware is not in this repository, so I do not know if it really sends decimals.
- **Existing tests:** `test/home_page_test.dart` uses `soil: ''` for a missing soil value. No test there depends on the advice for a missing temperature, humidity, or light value, as far as I read it.

## Files changed

- `/home/user/AgriPedia-AppDev/test/sensor_advice_test.dart` — the reproduction and control tests
