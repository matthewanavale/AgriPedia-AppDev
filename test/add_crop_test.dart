import 'dart:async';

import 'package:agripedia/AddCrop.dart';
import 'package:agripedia/CropFormPage.dart';
import 'package:agripedia/CropManager.dart';
import 'package:agripedia/HomePage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';

void main() {
  const scannerText = 'Fake scanner';
  late FakeSensorSource source;
  late CropDataManager manager;
  late void Function(String? code) scan;

  setUpAll(loadAppFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    source = FakeSensorSource();
    manager = CropDataManager(source: source);
  });

  /// Opens the scanner on top of the Home page.
  Future<void> openScanner(WidgetTester tester) async {
    setPhone(tester, size: const Size(400, 900));
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(testApp(
      manager,
      const MyHomePage(weatherCard: Text('Fake weather')),
      navigatorKey: navigatorKey,
    ));
    await tester.pumpAndSettle();
    navigatorKey.currentState!.push(MaterialPageRoute<void>(
      builder: (_) => AddCrop(
        source: source,
        scannerBuilder: (context, onCode) {
          scan = onCode;
          return const Text(scannerText);
        },
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text(scannerText), findsOneWidget);
  }

  void expectHome() {
    expect(find.byType(MyHomePage), findsOneWidget);
    expect(find.byType(AddCrop), findsNothing);
    expect(find.byType(CropFormPage), findsNothing);
  }

  Future<void> expectMessage(
    WidgetTester tester,
    String title,
    String text,
  ) async {
    expect(find.text(title), findsOneWidget);
    expect(find.text(text), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.byType(AddCrop), findsOneWidget);
    expect(find.byType(CropFormPage), findsNothing);
    expect(tester.takeException(), isNull);
  }

  testWidgets('AC7: a scan opens the Add screen and stores nothing',
      (tester) async {
    await openScanner(tester);
    scan('s1');
    await tester.pumpAndSettle();
    expect(find.byType(CropFormPage), findsOneWidget);
    expect(source.checks, ['s1']);
    expect(manager.cropList, isEmpty);
    expect(await readStoredCrops(), isEmpty);
  });

  testWidgets('AC8: "Save crop" goes to the Home page, which shows the crop',
      (tester) async {
    await openScanner(tester);
    scan('s1');
    await tester.pumpAndSettle();
    expect(find.byType(CropFormPage), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Sweet basil');
    await tester.ensureVisible(find.text('Save crop'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save crop'));
    await tester.pumpAndSettle();

    expectHome();
    expect(find.text('Sweet basil'), findsWidgets);
    expect((await readStoredCrops()).single['devID'], 's1');
    expect(source.activeFor('s1'), 1);
  });

  for (final button in ['Back button', 'system back button']) {
    testWidgets('AC10: the $button on Add stores nothing and goes Home',
        (tester) async {
      await openScanner(tester);
      scan('s1');
      await tester.pumpAndSettle();
      expect(find.byType(CropFormPage), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Sweet basil');
      if (button == 'Back button') {
        await tester.tap(find.byTooltip('Back'));
      } else {
        await tester.binding.handlePopRoute();
      }
      await tester.pumpAndSettle();
      expectHome();
      expect(manager.cropList, isEmpty);
      expect(await readStoredCrops(), isEmpty);
    });
  }

  for (final code in [null, '', 'https://example.com/a', 'a.b']) {
    testWidgets('AC11: the code "$code" is not a sensor code', (tester) async {
      await openScanner(tester);
      scan(code);
      await tester.pumpAndSettle();
      await expectMessage(
        tester,
        'That is not a sensor code',
        'Use the square code on the side of your AgriPedia sensor.',
      );
      expect(source.checks, isEmpty);
    });
  }

  for (final (name, shown) in [('Kamatis', 'Kamatis'), ('', 's1')]) {
    testWidgets('AC11: the user already has the sensor "$shown"',
        (tester) async {
      storeCrops([crop('s1', name: name)]);
      await openScanner(tester);
      scan('s1');
      await tester.pumpAndSettle();
      await expectMessage(
        tester,
        'You already have this sensor',
        'It is saved as "$shown". To change it, go to the Analysis page.',
      );
      expect(source.checks, isEmpty);
      expect(manager.cropList, hasLength(1));
    });
  }

  testWidgets('AC11: the sensor has no data', (tester) async {
    source.onCheck = (_) async => false;
    await openScanner(tester);
    scan('s1');
    await tester.pumpAndSettle();
    await expectMessage(
      tester,
      'This sensor has no readings yet',
      'Turn the sensor on and check its Wi-Fi. Then try again.',
    );
  });

  testWidgets('AC11: the read fails', (tester) async {
    source.onCheck = (_) async => throw Exception('fake read error');
    await openScanner(tester);
    scan('s1');
    await tester.pumpAndSettle();
    await expectMessage(
      tester,
      'We could not check the sensor',
      'Check your internet connection. Then try again.',
    );
  });

  testWidgets('AC11: the read takes more than 10 seconds', (tester) async {
    final answer = Completer<bool>();
    source.onCheck = (_) => answer.future;
    await openScanner(tester);
    scan('s1');
    await tester.pump();
    await tester.pump(const Duration(seconds: 9));
    expect(find.text('Checking the sensor'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    await expectMessage(
      tester,
      'We could not check the sensor',
      'Check your internet connection. Then try again.',
    );

    // A late answer must not open the form.
    answer.complete(true);
    await tester.pumpAndSettle();
    expect(find.byType(CropFormPage), findsNothing);
  });

  testWidgets('AC12: more scans during a check open only one screen',
      (tester) async {
    final answer = Completer<bool>();
    source.onCheck = (_) => answer.future;
    await openScanner(tester);
    final firstScan = scan;
    firstScan('s1');
    firstScan('s1');
    await tester.pump();
    expect(find.text('Checking the sensor'), findsOneWidget);
    // The camera is off during the check.
    expect(find.text(scannerText), findsNothing);
    firstScan('s1');
    answer.complete(true);
    await tester.pumpAndSettle();
    expect(find.byType(CropFormPage), findsOneWidget);
    expect(source.checks, ['s1']);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expectHome();
  });

  testWidgets('AC10: a back during the check opens no screen later',
      (tester) async {
    final answer = Completer<bool>();
    source.onCheck = (_) => answer.future;
    await openScanner(tester);
    scan('s1');
    await tester.pump();
    expect(find.text('Checking the sensor'), findsOneWidget);
    await tester.binding.handlePopRoute();
    // The check shows an animation, so `pumpAndSettle` starts after it closes.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    answer.complete(true);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expectHome();
    expect(manager.cropList, isEmpty);
  });

  testWidgets('AC25: after "Try again", the same code starts a new check',
      (tester) async {
    source.onCheck = (_) async => false;
    await openScanner(tester);
    scan('s1');
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text(scannerText), findsNothing);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text(scannerText), findsOneWidget);
    expect(find.text('Try again'), findsNothing);

    source.onCheck = (_) async => true;
    scan('s1');
    await tester.pumpAndSettle();
    expect(source.checks, ['s1', 's1']);
    expect(find.byType(CropFormPage), findsOneWidget);
  });

  testWidgets('the scan screen has the background of the other pages',
      (tester) async {
    const background = Color.fromRGBO(246, 245, 245, 1);
    source.onCheck = (_) async => false;
    await openScanner(tester);

    void expectBackground() {
      Finder inPage(Type type) => find.descendant(
          of: find.byType(AddCrop), matching: find.byType(type));
      final page = tester.widget<Scaffold>(inPage(Scaffold));
      final bar = tester.widget<AppBar>(inPage(AppBar));
      expect([page.backgroundColor, bar.backgroundColor],
          [background, background]);
    }

    expectBackground();
    scan('s1');
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
    expectBackground();
  });

  testWidgets('AC34: the scanner has no QR button', (tester) async {
    await openScanner(tester);
    expect(find.byIcon(Icons.qr_code), findsNothing);
  });
}
