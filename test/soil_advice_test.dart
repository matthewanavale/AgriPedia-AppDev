import 'package:agripedia/FuzzyLogic.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

void main() {
  const noReading = ('No reading yet', 'Check that the sensor is on.');
  const tooDry = ('Too dry', 'Water now.');
  const aLittleDry = ('A little dry', 'Water lightly.');
  const good = ('Good', 'No need to water.');
  const aLittleWet = ('A little wet', 'Wait before you water again.');
  const tooWet = ('Too wet', 'Stop watering. Let the soil drain.');

  (String, String) wordsFor(String raw, SoilNeed need) {
    final result = FuzzyLogic.soilResult(raw, need);
    return (result.label, result.advice);
  }

  final limits = {
    SoilNeed.dry: {
      0: tooDry,
      9: tooDry,
      10: aLittleDry,
      19: aLittleDry,
      20: good,
      40: good,
      41: aLittleWet,
      50: aLittleWet,
      51: tooWet,
      100: tooWet,
    },
    SoilNeed.damp: {
      0: tooDry,
      39: tooDry,
      40: aLittleDry,
      49: aLittleDry,
      50: good,
      70: good,
      71: aLittleWet,
      80: aLittleWet,
      81: tooWet,
      100: tooWet,
    },
    SoilNeed.wet: {
      0: tooDry,
      59: tooDry,
      60: aLittleDry,
      69: aLittleDry,
      70: good,
      90: good,
      91: aLittleWet,
      100: aLittleWet,
    },
  };

  for (final need in limits.entries) {
    test('AC1: ${need.key.name} soil changes its words at each limit', () {
      for (final limit in need.value.entries) {
        expect(
          wordsFor('${rawSoil(limit.key)}', need.key),
          limit.value,
          reason: '${need.key.name} at ${limit.key}%',
        );
      }
    });
  }

  test('AC1: the app rounds the percent before it finds the result', () {
    // 496 is 49.33% and 498 is 49.67%.
    expect(FuzzyLogic.soilPercent('496'), 49);
    expect(wordsFor('496', SoilNeed.damp), aLittleDry);
    expect(FuzzyLogic.soilPercent('498'), 50);
    expect(wordsFor('498', SoilNeed.damp), good);
  });

  test('AC2: the percent stays in the range 0 to 100', () {
    expect(FuzzyLogic.soilPercent('200'), 0);
    expect(FuzzyLogic.soilPercent('800'), 100);
    expect(FuzzyLogic.soilPercent('100'), 0);
    expect(FuzzyLogic.soilPercent('900'), 100);
  });

  for (final raw in ['', 'N/A', 'abc', 'NaN', 'Infinity']) {
    test('AC3: the value "$raw" gives no reading', () {
      expect(FuzzyLogic.soilPercent(raw), isNull);
      for (final need in SoilNeed.values) {
        expect(wordsFor(raw, need), noReading);
      }
    });
  }

  test('AC3: a value with decimals is a number', () {
    expect(FuzzyLogic.soilPercent('500.5'), 50);
    expect(wordsFor('500.5', SoilNeed.damp), good);
  });

  test('AC19: each result has the icon of the table', () {
    expect(
      {for (final result in SoilResult.values) result: result.icon},
      {
        SoilResult.noReading: Icons.question_mark,
        SoilResult.tooDry: Icons.water_drop,
        SoilResult.aLittleDry: Icons.water_drop,
        SoilResult.good: Icons.check,
        SoilResult.aLittleWet: Icons.waves,
        SoilResult.tooWet: Icons.waves,
      },
    );
  });
}
