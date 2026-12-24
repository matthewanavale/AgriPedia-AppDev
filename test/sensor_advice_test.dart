// Wrong sensor advice on the Home page. The symptom groups reproduce the bug,
// and say only which advice must not show. The AC tests check the words of
// docs/specs/fix-wrong-sensor-advice.md.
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

  Future<void> openHome(
    WidgetTester tester,
    CropData stored, {
    List<CropData> more = const [],
    Size size = const Size(400, 2000),
    double textScale = 1,
    void Function(String title)? onNotify,
  }) async {
    setPhone(tester, size: size, textScale: textScale);
    storeCrops([stored, ...more]);
    await tester.pumpWidget(testApp(
      manager,
      MyHomePage(
        weatherCard: const SizedBox(height: 180),
        notify: ({required title, required body}) async =>
            onNotify?.call(title),
      ),
    ));
    await tester.pumpAndSettle();
    expect(manager.cropList, hasLength(1 + more.length));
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

  // The lines of the task cards of `crop('s1')`, in the order of the page.
  const kinds = ['temperature', 'humidity', 'light'];
  const usualLines = [
    [
      'Basil',
      'Status: Temperature is optimal (18°C - 26°C).',
      'Task: Temperature is optimal.',
    ],
    [
      'Basil',
      'Status: Humidity is within the optimal range (50-70%).',
      'Task: No need to add or reduce moisture',
    ],
    [
      'Basil',
      'Status: Light intensity is optimal.',
      'Task: No lighting adjustments needed.',
    ],
    ['Basil', 'Soil: Good', 'Task: No need to water.'],
  ];
  const missingLines = [
    [
      'Basil',
      'Temperature: No reading yet',
      'Task: Check that the sensor is on.',
    ],
    [
      'Basil',
      'Humidity: No reading yet',
      'Task: Check that the sensor is on.',
    ],
    [
      'Basil',
      'Light: No reading yet',
      'Task: Check that the sensor is on.',
    ],
    [
      'Basil',
      'Soil: No reading yet',
      'Task: Check that the sensor is on.',
    ],
  ];
  final newPlant = crop(
    's1',
    temperature: '',
    humidity: '',
    lightIntensity: '',
    soil: '',
  );

  /// All the lines of each task card, in the order of the page.
  List<List<String?>> cardLines(WidgetTester tester) => [
        for (final card in tester.widgetList(find.byType(CropTaskCard)))
          [
            for (final text in tester.widgetList<Text>(find.descendant(
              of: find.byWidget(card),
              matching: find.byType(Text),
            )))
              text.data,
          ],
      ];

  for (final (index, kind) in kinds.indexed) {
    for (final value in ['', 'N/A', 'null', 'nan', 'NaN', 'Infinity', 'abc']) {
      testWidgets('AC1: $kind "$value" shows only "No reading yet"',
          (tester) async {
        await openHome(tester, cropWith(kind, value));
        expect(cardLines(tester)[index], missingLines[index]);
        expect(
          find.descendant(
            of: find.byType(CropTaskCard).at(index),
            matching: find.byIcon(Icons.question_mark),
          ),
          findsOneWidget,
        );
      });
    }

    testWidgets('AC2: with no $kind, the other cards show their usual advice',
        (tester) async {
      await openHome(tester, cropWith(kind, ''));
      expect(cardLines(tester), [
        for (var i = 0; i < usualLines.length; i++)
          i == index ? missingLines[i] : usualLines[i],
      ]);
    });
  }

  testWidgets('AC7: a reading replaces "No reading yet" with no restart',
      (tester) async {
    await openHome(tester, newPlant);
    expect(cardLines(tester), missingLines);
    source.send('s1', '2025-06-15', {'10:00:00': reading()});
    await tester.pumpAndSettle();
    expect(cardLines(tester), usualLines);
  });

  testWidgets('AC3: a live reading with decimals shows its advice',
      (tester) async {
    await openHome(tester, newPlant);
    source.send('s1', '2025-06-15', {
      '10:00:00': reading(temp: 25.5, humidity: 60.5, light: 300.5),
    });
    await tester.pumpAndSettle();
    expect(cardLines(tester), usualLines);
  });

  testWidgets(
      'AC8: missing, decimal, and moderate light readings send no alert',
      (tester) async {
    final sent = <String>[];
    await openHome(
      tester,
      newPlant,
      more: [
        for (final (index, value) in ['N/A', 'null', 'NaN', 'abc'].indexed)
          crop(
            'missing-$index',
            temperature: value,
            humidity: value,
            lightIntensity: value,
          ),
        crop(
          'decimals',
          temperature: '25.5',
          humidity: '60.5',
          lightIntensity: '300.5',
        ),
        for (final value in ['201', '240', '279'])
          crop('light-$value', lightIntensity: value),
      ],
      onNotify: sent.add,
    );
    expect(sent, isEmpty);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('AC9: the missing-reading cards fit 360x640, text x$scale',
        (tester) async {
      await openHome(
        tester,
        newPlant,
        size: const Size(360, 640),
        textScale: scale,
      );
      expectNoOverflow(tester);
      expect(cardLines(tester), missingLines);
      for (final lines in missingLines) {
        for (final line in lines) {
          expectInFull(tester, line);
        }
      }
      for (final card in find.byType(CropTaskCard).evaluate()) {
        final box = card.renderObject! as RenderBox;
        final left = box.localToGlobal(Offset.zero).dx;
        expect(left, greaterThanOrEqualTo(0));
        expect(left + box.size.width, lessThanOrEqualTo(360));
      }
    });
  }

  testWidgets(
      'AC9: a screen reader reads each missing-reading card as one unit',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await openHome(tester, newPlant);
    for (final (index, lines) in missingLines.indexed) {
      final task = find.descendant(
        of: find.byType(CropTaskCard).at(index),
        matching: find.textContaining('Task: '),
      );
      expect(tester.getSemantics(task).label, lines.join('\n'));
    }
    semantics.dispose();
  });
}
