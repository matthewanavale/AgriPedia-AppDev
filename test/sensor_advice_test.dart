// Reproduces wrong sensor advice on the Home page. These tests say only which
// advice must not show. The fix spec decides the words that show in its place.
import 'package:agripedia/CropData.dart';
import 'package:agripedia/CropManager.dart';
import 'package:agripedia/HomePage.dart';
import 'package:agripedia/widgets/crop_cards.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

const _coldTask = 'Move the plant to a warmer location.';
const _coldStatus = 'Temperature is below 10°C.';
const _dryAirTask = 'Start misting or spraying water.';
const _dryAirStatus = 'Humidity is below 50%.';
const _darkTask = 'Consider increasing exposure to sunlight.';
const _darkStatus = 'Light intensity is low.';
const _glareTask = 'Move the plants to a shaded area.';
const _glareStatus = 'Light intensity is very high.';

/// The status and the task of each reading when the app reads it as 0.
const _adviceForZero = {
  'temperature': [_coldStatus, _coldTask],
  'humidity': [_dryAirStatus, _dryAirTask],
  'light': [_darkStatus, _darkTask],
};

void main() {
  late FakeSensorSource source;
  late CropDataManager manager;

  setUpAll(loadAppFonts);
  setUp(() {
    source = FakeSensorSource();
    manager = CropDataManager(source: source);
  });

  Future<void> openHome(WidgetTester tester, CropData stored) async {
    setPhone(tester, size: const Size(400, 2000));
    storeCrops([stored]);
    await tester.pumpWidget(testApp(
      manager,
      MyHomePage(
        weatherCard: const SizedBox(height: 180),
        notify: ({required title, required body}) async {},
      ),
    ));
    await tester.pumpAndSettle();
    expect(manager.cropList, hasLength(1));
    expect(find.byType(CropTaskCard), findsWidgets);
  }

  /// A crop with one reading set to [value]. The other readings are good.
  CropData cropWith(String kind, String value) => crop(
        's1',
        temperature: kind == 'temperature' ? value : '25',
        humidity: kind == 'humidity' ? value : '60',
        lightIntensity: kind == 'light' ? value : '300',
      );

  void expectNotShown(List<String> texts) {
    for (final text in texts) {
      expect(find.textContaining(text), findsNothing, reason: text);
    }
  }

  group('symptom 1: no reading gets no advice for 0', () {
    // '' is a crop with no data yet. 'N/A' is a reading without the key.
    for (final kind in _adviceForZero.keys) {
      for (final value in ['', 'N/A']) {
        testWidgets('$kind "$value"', (tester) async {
          await openHome(tester, cropWith(kind, value));
          expectNotShown(_adviceForZero[kind]!);
        });
      }
    }
  });

  group('symptom 2: a decimal reading gets no advice for 0', () {
    for (final (kind, value) in [
      ('temperature', '25.5'),
      ('humidity', '60.5'),
      ('light', '300.5'),
    ]) {
      testWidgets('$kind $value', (tester) async {
        await openHome(tester, cropWith(kind, value));
        expectNotShown(_adviceForZero[kind]!);
      });
    }

    testWidgets('a live reading with decimals', (tester) async {
      await openHome(
        tester,
        crop('s1', temperature: '', humidity: '', lightIntensity: ''),
      );
      source.send('s1', '2025-06-15', {
        '10:00:00': reading(temp: 25.5, humidity: 60.5, light: 300.5),
      });
      await tester.pumpAndSettle();
      expect(manager.cropList.single.temperature, '25.5');
      expectNotShown([for (final texts in _adviceForZero.values) ...texts]);
    });
  });

  group('symptom 3: light from 201 to 279 is not very high', () {
    for (final value in ['201', '240', '279']) {
      testWidgets('light $value', (tester) async {
        await openHome(tester, cropWith('light', value));
        expectNotShown([_glareStatus, _glareTask]);
      });
    }
  });

  // These pass before the fix. They show that the tests above can tell the
  // inputs apart.
  group('controls', () {
    for (final kind in _adviceForZero.keys) {
      testWidgets('a real 0 for $kind gets the advice for 0', (tester) async {
        await openHome(tester, cropWith(kind, '0'));
        for (final text in _adviceForZero[kind]!) {
          expect(find.textContaining(text), findsOneWidget, reason: text);
        }
      });
    }

    for (final value in ['200', '280']) {
      testWidgets('light $value is not very high', (tester) async {
        await openHome(tester, cropWith('light', value));
        expectNotShown([_glareStatus, _glareTask]);
      });
    }

    testWidgets('light 451 is very high', (tester) async {
      await openHome(tester, cropWith('light', '451'));
      expect(find.textContaining(_glareStatus), findsOneWidget);
    });

    testWidgets('whole numbers in the good ranges', (tester) async {
      await openHome(tester, crop('s1'));
      expectNotShown([
        for (final texts in _adviceForZero.values) ...texts,
        _glareStatus,
        _glareTask,
      ]);
    });
  });
}
