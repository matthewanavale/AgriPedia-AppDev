import 'dart:async';
import 'dart:convert';

import 'package:agripedia/AnalysisPage.dart';
import 'package:agripedia/CropManager.dart';
import 'package:agripedia/Cropedia.dart';
import 'package:agripedia/HomePage.dart';
import 'package:agripedia/NavigationBar.dart';
import 'package:agripedia/main.dart';
import 'package:agripedia/widgets/crop_cards.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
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

    final button = find.widgetWithText(ElevatedButton, 'Continue');

    /// Opens the Welcome page, with a small page in the place of the tabs.
    Future<void> openWelcome(
      WidgetTester tester,
      Size size, {
      double textScale = 1,
    }) async {
      setPhone(tester, size: size, textScale: textScale);
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(fontFamily: 'Inter'),
        routes: {'/second': (_) => const Text('Second page')},
        home: const MyWelcomePage(),
      ));
      // The page removes the splash screen after 5 seconds.
      await tester.pump(const Duration(seconds: 5));
    }

    double pictureHeight(WidgetTester tester) =>
        tester.getSize(find.byType(SvgPicture)).height;

    for (final size in const [Size(360, 640), Size(360, 780)]) {
      final name = '${size.width.toInt()}x${size.height.toInt()}';
      testWidgets('AC10: "Continue" shows with no scroll at $name dp',
          (tester) async {
        await openWelcome(tester, size);
        final layoutError = tester.takeException();
        expect(tester.getRect(button).bottom, lessThanOrEqualTo(size.height));
        expect(button.hitTestable(), findsOneWidget);
        expect(layoutError, isNull);
        expectNoOverflow(tester);
        expect(pictureHeight(tester), inExclusiveRange(200, 580));
        // The page has nothing to scroll.
        final page = tester.state<ScrollableState>(find.byType(Scrollable));
        expect(page.position.maxScrollExtent, 0);
      });
    }

    for (final (size, scale) in const [
      (Size(360, 640), 2.0),
      (Size(640, 360), 1.0),
    ]) {
      final name = '${size.width.toInt()}x${size.height.toInt()}';
      testWidgets('AC11: a scroll shows "Continue" at $name dp, text x$scale',
          (tester) async {
        await openWelcome(tester, size, textScale: scale);
        expectNoOverflow(tester);
        await tester.dragFrom(
          size.center(Offset.zero),
          const Offset(0, -2000),
        );
        await tester.pumpAndSettle();
        expect(tester.getRect(button).bottom, lessThanOrEqualTo(size.height));
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(find.text('Second page'), findsOneWidget);
      });
    }

    for (final (size, height) in const [
      (Size(411, 891), 580.0),
      (Size(640, 360), 200.0),
    ]) {
      final name = '${size.width.toInt()}x${size.height.toInt()}';
      testWidgets('AC12: the picture is $height dp high at $name dp',
          (tester) async {
        await openWelcome(tester, size);
        final layoutError = tester.takeException();
        expect(pictureHeight(tester), height);
        expect(layoutError, isNull);
      });
    }
  });

  group('the Welcome picture', () {
    for (final (size, fit) in const [
      (Size(360, 640), BoxFit.cover),
      (Size(640, 360), BoxFit.contain),
    ]) {
      final name = '${size.width.toInt()}x${size.height.toInt()}';
      testWidgets('the fit is ${fit.name} at $name dp', (tester) async {
        setPhone(tester, size: size);
        await tester.pumpWidget(testApp(manager, const MyWelcomePage()));
        await tester.pump(const Duration(seconds: 5));
        final picture = tester.widget<SvgPicture>(find.byType(SvgPicture));
        expect(picture.fit, fit);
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

    testWidgets('the names of the other tabs are readable on white',
        (tester) async {
      await openNavigation(tester);
      final color = bar(tester).unselectedItemColor!;
      final contrast = 1.05 / (color.computeLuminance() + 0.05);
      expect(contrast, greaterThanOrEqualTo(4.5));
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

    testWidgets('AC13: each tab opens its own page', (tester) async {
      const pages = {
        'Home': MyHomePage,
        'Analysis': Analysis,
        'Cropedia': CropInfo,
      };
      await openNavigation(tester);
      // The last tap goes back to the first tab.
      for (final label in [...pages.keys, 'Home']) {
        await tester.tap(
          find.descendant(
            of: find.byType(BottomNavigationBar),
            matching: find.text(label),
          ),
        );
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull, reason: 'tab "$label"');
        for (final MapEntry(key: name, value: page) in pages.entries) {
          expect(
            find.byType(page),
            name == label ? findsOneWidget : findsNothing,
            reason: 'tab "$label"',
          );
        }
      }
      expect(bar(tester).items.map((item) => item.label), pages.keys);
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
