import 'dart:async';

import 'package:agripedia/AddCrop.dart';
import 'package:agripedia/CropData.dart';
import 'package:agripedia/CropManager.dart';
import 'package:agripedia/FuzzyLogic.dart';
import 'package:agripedia/HomePage.dart';
import 'package:agripedia/widgets/crop_cards.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';

void main() {
  const weather = SizedBox(height: 180, child: Text('Fake weather'));
  final longName = 'Kamatis sa tabi ng bakod malapit sa gate'.padRight(40, 'x');

  late FakeSensorSource source;
  late CropDataManager manager;

  setUpAll(loadAppFonts);
  setUp(() {
    source = FakeSensorSource();
    manager = CropDataManager(source: source);
  });

  Future<void> openHome(
    WidgetTester tester,
    List<CropData> crops, {
    List<String> damaged = const [],
    Size size = const Size(400, 2000),
    double textScale = 1,
    Future<void> Function({required String title, required String body})?
        notify,
  }) async {
    // The phone is tall, so that only AC33 depends on the page height.
    setPhone(tester, size: size, textScale: textScale);
    // The damaged entries are first, so that the page must not depend on order.
    SharedPreferences.setMockInitialValues({
      'crops': [...damaged, ...crops.map(storedCrop)],
    });
    await tester.pumpWidget(testApp(
      manager,
      MyHomePage(weatherCard: weather, notify: notify),
    ));
    await tester.pumpAndSettle();
    expect(manager.cropList, hasLength(crops.length));
  }

  /// The crop card of one crop.
  Finder summaryOf(String devID) => find.byWidgetPredicate(
        (w) => w is CropSummaryCard && w.crop.devID == devID,
      );

  /// The task card of one crop that has [text].
  Finder taskOf(String devID, String text) => find.ancestor(
        of: find.textContaining(text),
        matching: find.byWidgetPredicate(
          (w) => w is CropTaskCard && w.crop.devID == devID,
        ),
      );

  testWidgets('AC18: the same soil value gives a result for each soil need',
      (tester) async {
    await openHome(tester, [
      crop('s1', soil: '${rawSoil(60)}', soilNeed: SoilNeed.dry),
      crop('s2', soil: '${rawSoil(60)}', soilNeed: SoilNeed.damp),
      crop('s3', soil: '${rawSoil(60)}', soilNeed: SoilNeed.wet),
    ]);
    for (final (devID, result, advice) in [
      ('s1', 'Too wet', 'Stop watering. Let the soil drain.'),
      ('s2', 'Good', 'No need to water.'),
      ('s3', 'A little dry', 'Water lightly.'),
    ]) {
      expect(
        find.descendant(
          of: summaryOf(devID),
          matching: find.textContaining(result),
        ),
        findsOneWidget,
        reason: 'crop card of $devID',
      );
      expect(taskOf(devID, result), findsOneWidget);
      expect(taskOf(devID, advice), findsOneWidget);
    }
  });

  for (final (percent, words, icon) in [
    (null, 'No reading yet', Icons.question_mark),
    (30, 'Too dry', Icons.water_drop),
    (45, 'A little dry', Icons.water_drop),
    (60, 'Good', Icons.check),
    (75, 'A little wet', Icons.waves),
    (90, 'Too wet', Icons.waves),
  ]) {
    testWidgets('AC19: "$words" shows with its icon, not "Condition"',
        (tester) async {
      await openHome(tester, [
        crop('s1', soil: percent == null ? '' : '${rawSoil(percent)}'),
      ]);
      expect(find.textContaining('Condition'), findsNothing);
      for (final card in [summaryOf('s1'), taskOf('s1', words)]) {
        expect(card, findsOneWidget);
        expect(
          find.descendant(of: card, matching: find.textContaining(words)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: card, matching: find.byIcon(icon)),
          findsOneWidget,
        );
      }
    });
  }

  testWidgets('AC19: the soil result says that it is about the soil',
      (tester) async {
    await openHome(tester, [crop('s1', soil: '${rawSoil(60)}')]);
    for (final card in [summaryOf('s1'), taskOf('s1', 'No need to water.')]) {
      expect(
        find.descendant(of: card, matching: find.text('Soil: Good')),
        findsOneWidget,
      );
    }
    expect(find.text('Status: Good'), findsNothing);
    // The other three task cards keep "Status".
    expect(find.textContaining('Status: '), findsNWidgets(3));
  });

  testWidgets('AC19: the icon does not move the status line', (tester) async {
    await openHome(tester, [crop('s1', soil: '${rawSoil(60)}')]);
    final card = taskOf('s1', 'No need to water.');
    double leftOf(String text) => tester
        .getTopLeft(
          find.descendant(of: card, matching: find.textContaining(text)),
        )
        .dx;
    expect(leftOf('Good'), leftOf('Task: '));
  });

  testWidgets('AC29: a screen reader reads each card as one unit',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await openHome(tester, [
      crop('s1', name: 'Kamatis', soil: '${rawSoil(20)}'),
      crop('s2', name: 'Rosemary', soil: '${rawSoil(60)}'),
    ]);

    // The crop cards are first on the page.
    final words = RegExp('Kamatis|Rosemary|Too dry|Good');
    final read = tester.semantics
        .simulatedAccessibilityTraversal()
        .expand((node) => words.allMatches(node.label))
        .map((match) => match[0]);
    expect(read.take(4), ['Kamatis', 'Too dry', 'Rosemary', 'Good']);

    for (final (name, devID) in [('Kamatis', 's1'), ('Rosemary', 's2')]) {
      final cards = find.byWidgetPredicate(
        (w) => w is CropTaskCard && w.crop.devID == devID,
      );
      expect(cards, findsNWidgets(4));
      for (var i = 0; i < 4; i++) {
        final text = find.descendant(
          of: cards.at(i),
          matching: find.textContaining('Task: '),
        );
        final label = tester.getSemantics(text).label;
        expect(name.allMatches(label), hasLength(1), reason: label);
        expect('Task: '.allMatches(label), hasLength(1), reason: label);
      }
    }
    semantics.dispose();
  });

  testWidgets('AC20: each crop shows the leaf icon, for every sensor ID',
      (tester) async {
    await openHome(tester, [
      crop('nodemCU-board-tomato', humidity: '40'),
      crop('nodemCU-board-chili', humidity: '40'),
      crop('sensor-3', humidity: '40'),
    ]);
    // One crop card and four task cards for each crop.
    expect(find.byType(LeafIcon), findsNWidgets(15));
    expect(
      find.descendant(
        of: find.byType(LeafIcon),
        matching: find.byType(Icon),
      ),
      findsNWidgets(15),
    );
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('AC21: dry soil and wet soil send no soil notification',
      (tester) async {
    final sent = <String>[];
    await openHome(
      tester,
      [
        crop('s1', soil: '${rawSoil(0)}'),
        crop('s2', soil: '${rawSoil(100)}'),
        crop('s3', soil: ''),
      ],
      notify: ({required title, required body}) async => sent.add(title),
    );
    // The other values are good, so there must be no notification at all.
    expect(sent, isEmpty);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('AC29: the cards fit 360 dp, text x$scale', (tester) async {
      expect(longName, hasLength(40));
      // The two crops together give the longest words of each task card.
      await openHome(
          tester,
          [
            crop(
              's1',
              name: longName,
              temperature: '40',
              lightIntensity: '100',
              soil: '${rawSoil(100)}',
            ),
            crop(
              's2',
              name: longName,
              temperature: '5',
              humidity: '90',
              lightIntensity: '400',
              soil: '',
            ),
          ],
          size: const Size(360, 2000),
          textScale: scale);
      expectNoOverflow(tester);
      expect(find.byType(CropSummaryCard), findsNWidgets(2));
      expect(find.byType(CropTaskCard), findsNWidgets(8));

      for (final text in [
        'Too wet',
        'Stop watering. Let the soil drain.',
        'No reading yet',
        'Check that the sensor is on.',
        'Move the plant to a significantly cooler location.',
        'Consider increasing exposure to sunlight.',
        'Reduce misting or spraying to lower humidity.',
      ]) {
        expectInFull(tester, text);
      }
      for (final name in tester.widgetList<Text>(find.text(longName))) {
        expect(name.maxLines, 1);
        expect(name.overflow, TextOverflow.ellipsis);
      }
      for (final card in find.byType(CropTaskCard).evaluate()) {
        final box = card.renderObject! as RenderBox;
        final left = box.localToGlobal(Offset.zero).dx;
        expect(left, greaterThanOrEqualTo(0));
        expect(left + box.size.width, lessThanOrEqualTo(360));
      }
    });
  }

  testWidgets('the cards are in the center of a wide phone', (tester) async {
    await openHome(tester, [crop('s1')], size: const Size(412, 2000));
    expect(tester.getCenter(find.byType(CropTaskCard).first).dx, 206);
  });

  testWidgets('AC29: a screen reader reads the full name', (tester) async {
    final semantics = tester.ensureSemantics();
    await openHome(tester, [crop('s1', name: longName)],
        size: const Size(360, 2000));
    expect(
      find.descendant(
        of: summaryOf('s1'),
        matching: find.bySemanticsLabel(RegExp(longName)),
      ),
      findsWidgets,
    );
    semantics.dispose();
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('AC33: the full page fits 360x640, text x$scale',
        (tester) async {
      // The scanner page opens with no camera.
      const camera = MethodChannel(
        'dev.steenbakker.mobile_scanner/scanner/method',
      );
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        camera,
        (call) async => call.method == 'request' ? false : null,
      );
      const cameraEvents = MethodChannel(
        'dev.steenbakker.mobile_scanner/scanner/event',
      );
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(cameraEvents, (call) async => null);

      await openHome(
          tester,
          [
            crop('s1', name: longName, soil: '${rawSoil(100)}'),
            crop('s2', soil: ''),
            crop('s3', soilNeed: SoilNeed.wet),
          ],
          size: const Size(360, 640),
          textScale: scale);
      expectNoOverflow(tester);

      // The user drags the page below the task list, which scrolls by itself.
      final add = find.text('Add Crop');
      final page = find.byType(Scrollable).first;
      expect(tester.widget<Scrollable>(page).axis, Axis.vertical);
      await tester.dragFrom(const Offset(180, 620), const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(add.hitTestable(), findsOneWidget);
      await tester.tap(add);
      await tester.pumpAndSettle();
      expect(find.byType(AddCrop), findsOneWidget);
    });
  }

  testWidgets('AC30: one listener after the user leaves Home and comes back',
      (tester) async {
    await openHome(tester, [crop('s1'), crop('s2')]);
    expect(source.activeTotal, 2);

    await tester.pumpWidget(testApp(manager, const Text('Other tab')));
    await tester.pumpAndSettle();
    expect(find.byType(MyHomePage), findsNothing);
    await tester.pumpWidget(
      testApp(manager, const MyHomePage(weatherCard: weather)),
    );
    await tester.pumpAndSettle();
    expect([source.activeFor('s1'), source.activeFor('s2')], [1, 1]);
  });

  testWidgets('AC31: a new reading changes the soil result on the page',
      (tester) async {
    await openHome(tester, [crop('s1', soil: '')]);
    expect(source.activeTotal, 1);
    source.send(
      's1',
      '2025-06-15',
      {'10:00:00': reading(soil: rawSoil(45))},
    );
    await tester.pumpAndSettle();
    expect(taskOf('s1', 'A little dry'), findsOneWidget);
  });

  group('damaged-plant note', () {
    const oneNote = '1 saved plant could not be loaded. It is still saved on '
        'this phone. You can add it again with Add Crop.';
    const twoNote = '2 saved plants could not be loaded. They are still saved '
        'on this phone. You can add them again with Add Crop.';
    const damaged = '{"devID":"s9","name":"Lihim';

    // By name, so that this file also compiles on the base of the fix, which
    // has no such widget.
    final note = find.byWidgetPredicate(
      (w) => w.runtimeType.toString() == 'DamagedPlantNote',
    );

    for (final (count, words) in [(1, oneNote), (2, twoNote)]) {
      testWidgets('AC7: the note shows its exact words for $count',
          (tester) async {
        await openHome(
          tester,
          [crop('s1')],
          damaged: List.filled(count, damaged),
        );
        expect(find.text(words), findsOneWidget);
        expect(find.textContaining('could not be loaded'), findsOneWidget);
      });
    }

    testWidgets('AC7: with no damaged entry, the note does not show',
        (tester) async {
      await openHome(tester, [crop('s1')]);
      expect(find.byType(CropSummaryCard), findsOneWidget);
      expect(note, findsNothing);
      expect(find.textContaining('could not be loaded'), findsNothing);
    });

    for (final scale in [1.0, 2.0]) {
      for (final (count, words) in [(1, oneNote), (2, twoNote)]) {
        testWidgets('AC8: the note for $count fits 360x640, text x$scale',
            (tester) async {
          await openHome(
            tester,
            [crop('s1')],
            damaged: List.filled(count, damaged),
            size: const Size(360, 640),
            textScale: scale,
          );
          expect(note, findsOneWidget);
          expect(
            find.descendant(of: note, matching: find.byType(Icon)),
            findsOneWidget,
          );
          expect(
            find.descendant(of: note, matching: find.text(words)),
            findsOneWidget,
          );
          expectNoOverflow(tester);
          expectInFull(tester, words);
          final box = tester.getRect(note);
          expect(box.left, greaterThanOrEqualTo(0));
          expect(box.right, lessThanOrEqualTo(360));
          expect(
            box.bottom,
            lessThanOrEqualTo(tester.getRect(summaryOf('s1')).top),
          );
        });
      }
    }

    testWidgets('AC9: a screen reader reads the note as one unit, and at once',
        (tester) async {
      final semantics = tester.ensureSemantics();
      await openHome(
        tester,
        [crop('s1', name: 'Kamatis')],
        damaged: [damaged],
      );
      final nodes = tester.semantics
          .simulatedAccessibilityTraversal()
          .where((node) => node.label.contains('could not be loaded'));
      expect(nodes, hasLength(1));
      expect(nodes.single.label, contains(oneNote));
      expect(nodes.single.label, isNot(contains('Kamatis')));
      expect(nodes.single.hasFlag(SemanticsFlag.isLiveRegion), isTrue);
      semantics.dispose();
    });

    testWidgets('AC15: with only damaged entries, the note is above the texts',
        (tester) async {
      await openHome(tester, [], damaged: [damaged, damaged]);
      final bottom = tester.getRect(find.text(twoNote)).bottom;
      for (final text in [
        'No Crops Found.\nPlease Add a Crop First.',
        'No Tasks Available.\nAdd a Crop First.',
      ]) {
        expect(find.text(text), findsOneWidget);
        expect(tester.getRect(find.text(text)).top, greaterThan(bottom));
      }
    });

    for (final (kind, entries) in [
      ('good entries only', <String>[]),
      ('a damaged entry', [damaged]),
    ]) {
      testWidgets('AC14: a view of the page logs no stored text ($kind)',
          (tester) async {
        final log = <String>[];
        await runZoned(
          () => openHome(
            tester,
            [crop('s1', name: 'Kamatis')],
            damaged: entries,
          ),
          zoneSpecification: ZoneSpecification(
            print: (_, __, ___, line) => log.add(line),
          ),
        );
        expect(log, isNotEmpty, reason: 'the test did not capture the log');
        expect(log.where(RegExp('Kamatis|Lihim').hasMatch), isEmpty);
      });
    }
  });
}
