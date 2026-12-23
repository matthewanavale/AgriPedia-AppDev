import 'dart:async';
import 'dart:convert';

import 'package:agripedia/CropManager.dart';
import 'package:agripedia/HomePage.dart';
import 'package:agripedia/NavigationBar.dart';
import 'package:agripedia/main.dart';
import 'package:agripedia/widgets/crop_cards.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';

void main() {
  late FakeSensorSource source;
  late CropDataManager manager;

  setUpAll(loadAppFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    source = FakeSensorSource();
    manager = CropDataManager(source: source);
  });

  group('S1: the Welcome page on a small phone', () {
    for (final size in const [Size(360, 640), Size(360, 780)]) {
      final name = '${size.width.toInt()}x${size.height.toInt()}';
      testWidgets('S1: the user can reach "Continue" at $name dp',
          (tester) async {
        setPhone(tester, size: size);
        await tester.pumpWidget(testApp(manager, const MyWelcomePage()));
        // The page removes the splash screen after 5 seconds.
        await tester.pump(const Duration(seconds: 5));
        final layoutError = tester.takeException();

        final button = find.widgetWithText(ElevatedButton, 'Continue');
        // Scrolls to the button, if the page can scroll.
        await tester.ensureVisible(button);
        await tester.pump();

        expect(
          tester.getRect(button).bottom,
          lessThanOrEqualTo(size.height),
          reason: '"Continue" is below the bottom of the screen',
        );
        expect(button.hitTestable(), findsOneWidget);
        expect(layoutError, isNull);
      });
    }
  });

  group('S2: one damaged entry in the stored crops', () {
    const damagedEntries = {
      'text that is not complete JSON': '{"devID":"s2","name":"Sili',
      'JSON with a missing field': '{"devID":"s2","name":"Sili"}',
    };

    /// Stores two good plants with [damaged] between them.
    void storeWithDamaged(String damaged) {
      SharedPreferences.setMockInitialValues({
        'crops': [
          storedCrop(crop('s1', name: 'Kamatis')),
          damaged,
          storedCrop(crop('s3', name: 'Basil')),
        ],
      });
    }

    /// The load of a cold start. Returns the error, if the load has one.
    Future<Object?> coldStartLoad() async {
      try {
        await manager.loadCrops();
        return null;
      } catch (e) {
        return e;
      }
    }

    for (final MapEntry(key: kind, value: damaged) in damagedEntries.entries) {
      test('S2: the good plants load ($kind)', () async {
        storeWithDamaged(damaged);
        final error = await coldStartLoad();

        expect(
          manager.cropList.map((c) => c.devID),
          ['s1', 's3'],
          reason: 'load error: $error',
        );
        expect(error, isNull);
      });

      test('S2: a new plant does not remove the stored plants ($kind)',
          () async {
        storeWithDamaged(damaged);
        final error = await coldStartLoad();
        manager.addCrop(crop('s4', name: 'Okra'));
        await pumpEventQueue();

        final prefs = await SharedPreferences.getInstance();
        final stored = [
          for (final key in prefs.getKeys()) '${prefs.get(key)}',
        ].join('\n');
        for (final entry in [
          storedCrop(crop('s1', name: 'Kamatis')),
          damaged,
          storedCrop(crop('s3', name: 'Basil')),
        ]) {
          expect(
            stored,
            contains(entry),
            reason: 'gone from storage. Load error: $error',
          );
        }
        expect(stored, contains('"devID":"s4"'));
      });
    }

    testWidgets('S2: the Home page shows the good plants after a cold start',
        (tester) async {
      setPhone(tester, size: const Size(400, 2000));
      storeWithDamaged(damagedEntries.values.first);
      await tester.pumpWidget(testApp(
        manager,
        const MyHomePage(weatherCard: SizedBox(height: 180)),
      ));
      await tester.pumpAndSettle();

      // A load error also fails this test.
      expect(find.byType(CropSummaryCard), findsNWidgets(2));
    });
  });

  group('S3: the bottom navigation bar', () {
    /// Opens the app at the Home tab. The location check never answers, so the
    /// weather card stays in its load state and calls no service.
    Future<void> openNavigation(WidgetTester tester) async {
      const geolocator = MethodChannel('flutter.baseflow.com/geolocator');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        geolocator,
        (_) => Completer<Object?>().future,
      );
      addTearDown(
        () => messenger.setMockMethodCallHandler(geolocator, null),
      );
      setPhone(tester, size: const Size(400, 900));
      await tester.pumpWidget(testApp(
        manager,
        DefaultAssetBundle(
          bundle: _WeatherIconBundle(),
          child: const MyNavigation(),
        ),
      ));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    }

    BottomNavigationBar bar(WidgetTester tester) =>
        tester.widget(find.byType(BottomNavigationBar));

    testWidgets('S3: the tabs are Home, Analysis, and Cropedia',
        (tester) async {
      await openNavigation(tester);
      expect(
        bar(tester).items.map((item) => item.label),
        ['Home', 'Analysis', 'Cropedia'],
      );
    });

    testWidgets('S3: a tap on each tab opens a screen with no error',
        (tester) async {
      await openNavigation(tester);
      for (final label in bar(tester).items.map((item) => item.label!)) {
        await tester.tap(
          find.descendant(
            of: find.byType(BottomNavigationBar),
            matching: find.text(label),
          ),
        );
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull, reason: 'tab "$label"');
      }
    });
  });
}

/// The assets of the app, with a small SVG in the place of
/// `assets/sunny.json`. The weather card reads that JSON file as an SVG while it
/// loads, and that error is not a part of the symptoms of this file.
class _WeatherIconBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key != 'assets/sunny.json') return rootBundle.load(key);
    const svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1 1"/>';
    return ByteData.sublistView(utf8.encode(svg));
  }
}
