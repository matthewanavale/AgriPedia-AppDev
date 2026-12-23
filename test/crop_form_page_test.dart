import 'package:agripedia/CropData.dart';
import 'package:agripedia/CropFormPage.dart';
import 'package:agripedia/CropManager.dart';
import 'package:agripedia/FuzzyLogic.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';

void main() {
  final today = DateTime(2025, 6, 15);
  DateTime now() => DateTime(2025, 6, 15, 13, 30);
  const nameError = 'Type a name for this plant';
  const lengthError = 'Use 40 characters or fewer';

  late CropDataManager manager;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    manager = CropDataManager(source: FakeSensorSource());
  });

  /// Opens the form on top of a page with the text "Page below".
  Future<void> open(
    WidgetTester tester,
    CropFormPage form, {
    String fontFamily = 'Inter',
  }) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(testApp(
      manager,
      const Scaffold(body: Text('Page below')),
      navigatorKey: navigatorKey,
      fontFamily: fontFamily,
    ));
    navigatorKey.currentState!
        .push(MaterialPageRoute<void>(builder: (_) => form));
    await tester.pumpAndSettle();
  }

  Future<void> openAdd(WidgetTester tester) =>
      open(tester, CropFormPage.add(deviceId: 's1', now: now));

  Future<void> openEdit(WidgetTester tester, CropData crop) {
    manager.addCrop(crop);
    return open(tester, CropFormPage.edit(crop: crop, now: now));
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    expect(find.text(text), findsOneWidget);
    await tester.ensureVisible(find.text(text));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> typeName(WidgetTester tester, String name) async {
    expect(find.byType(TextField), findsOneWidget);
    await tester.enterText(find.byType(TextField), name);
    await tester.pumpAndSettle();
  }

  Future<DatePickerDialog> openPicker(WidgetTester tester) async {
    final field = find.byKey(CropFormPage.dateFieldKey);
    expect(field, findsOneWidget);
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    await tester.tap(field);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(DatePickerDialog), findsOneWidget);
    return tester.widget(find.byType(DatePickerDialog));
  }

  void expectSelected(WidgetTester tester, SoilNeed need) {
    final radios = find.byWidgetPredicate((w) => w is Radio<SoilNeed>);
    expect(radios, findsNWidgets(3));
    for (final radio in tester.widgetList<Radio<SoilNeed>>(radios)) {
      expect(radio.groupValue, need);
    }
  }

  String nameInField(WidgetTester tester) {
    expect(find.byType(TextField), findsOneWidget);
    return tester
        .widget<EditableText>(find.byType(EditableText))
        .controller
        .text;
  }

  // This group is first, because it needs the solid default test font. The
  // contrast check reads pixels, and the thin lines of Inter look grey to it.
  group('Accessibility', () {
    testWidgets('the form meets the touch, label, and contrast rules',
        (tester) async {
      final semantics = tester.ensureSemantics();
      await openAdd(tester);
      expect(find.text('Save crop'), findsOneWidget);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });

    for (final (title, isEdit) in [
      ('Tell us about this plant', false),
      ('Edit crop', true),
    ]) {
      testWidgets('a screen reader announces the screen "$title"',
          (tester) async {
        final semantics = tester.ensureSemantics();
        await (isEdit ? openEdit(tester, crop('s1')) : openAdd(tester));
        final node = tester.getSemantics(find.text(title));
        expect(node.label, title);
        expect(node.hasFlag(SemanticsFlag.namesRoute), isTrue);
        semantics.dispose();
      });
    }
  });

  testWidgets('the cursor and the date picker use the app green and Inter',
      (tester) async {
    const green = Color.fromRGBO(0, 105, 46, 1);
    // The real app has Montserrat as the default font.
    await open(
      tester,
      CropFormPage.add(deviceId: 's1', now: now),
      fontFamily: 'Montserrat',
    );
    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect(field.cursorColor, green);
    expect(field.style.fontFamily, 'Inter');

    await openPicker(tester);
    final picker = tester.element(find.byType(DatePickerDialog));
    expect(Theme.of(picker).colorScheme.primary, green);
    for (final text in ['OK', '10']) {
      final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
      expect(paragraph.text.style!.fontFamily, 'Inter', reason: text);
    }
  });

  group('Add', () {
    setUpAll(loadAppFonts);

    testWidgets('AC17: damp and the date of today are selected',
        (tester) async {
      await openAdd(tester);
      expect(find.text('Tell us about this plant'), findsOneWidget);
      expect(find.text('What are you growing?'), findsOneWidget);
      expect(find.text('How does it like its soil?'), findsOneWidget);
      expect(find.text('Date planted'), findsOneWidget);
      expect(nameInField(tester), '');
      expectSelected(tester, SoilNeed.damp);
      expect(find.text('06/15/2025'), findsOneWidget);
    });

    testWidgets('the form shows each choice with its examples and range',
        (tester) async {
      await openAdd(tester);
      for (final text in [
        'Let it dry out',
        'Cactus, aloe, rosemary',
        '20 to 40%',
        'Keep it damp',
        'Tomato, chili, eggplant',
        '50 to 70%',
        'Keep it wet',
        'Kangkong, gabi',
        '70 to 90%',
      ]) {
        expect(find.textContaining(text), findsWidgets, reason: text);
      }
    });

    testWidgets('AC8: "Save crop" stores all values and closes the form',
        (tester) async {
      await openAdd(tester);
      await typeName(tester, 'Aloe by the gate');
      await tapText(tester, 'Let it dry out');
      expectSelected(tester, SoilNeed.dry);
      await openPicker(tester);
      await tapText(tester, '10');
      await tapText(tester, 'OK');
      expect(find.text('06/10/2025'), findsOneWidget);
      expect(manager.cropList, isEmpty);
      await tapText(tester, 'Save crop');

      expect(find.text('Page below'), findsOneWidget);
      final stored = (await readStoredCrops()).single;
      expect(stored['devID'], 's1');
      expect(stored['name'], 'Aloe by the gate');
      expect(stored['plantedDate'], '06/10/2025');
      expect(stored['soilNeed'], 'dry');
      expect(manager.cropList.single.soilNeed, SoilNeed.dry);
    });

    testWidgets('AC17: the user cannot pick a future date', (tester) async {
      await openAdd(tester);
      final picker = await openPicker(tester);
      expect(DateUtils.dateOnly(picker.lastDate), today);
      expect(DateUtils.dateOnly(picker.initialDate!), today);
    });

    for (final name in ['', '   ']) {
      testWidgets('AC16: the name "$name" shows an error and does not save',
          (tester) async {
        await openAdd(tester);
        await typeName(tester, name);
        expect(find.text(nameError), findsNothing);
        await tapText(tester, 'Save crop');
        expect(find.text(nameError), findsOneWidget);
        expect(find.byType(CropFormPage), findsOneWidget);
        expect(manager.cropList, isEmpty);
      });
    }

    testWidgets('AC16: the app removes spaces at the ends', (tester) async {
      await openAdd(tester);
      await typeName(tester, '  Sweet basil  ');
      await tapText(tester, 'Save crop');
      expect(manager.cropList.single.name, 'Sweet basil');
    });

    testWidgets('AC16: the limit is 40 characters', (tester) async {
      await openAdd(tester);
      await typeName(tester, 'a' * 41);
      await tapText(tester, 'Save crop');
      expect(find.text(lengthError), findsOneWidget);
      expect(manager.cropList, isEmpty);

      // One emoji is one character, but two UTF-16 units.
      await typeName(tester, '🌱' * 40);
      await tapText(tester, 'Save crop');
      expect(manager.cropList.single.name, '🌱' * 40);
    });
  });

  group('Edit', () {
    setUpAll(loadAppFonts);

    testWidgets('AC13: a save with no change keeps every value',
        (tester) async {
      final wet = crop('s1', name: 'Gabi', soilNeed: SoilNeed.wet);
      await openEdit(tester, wet);
      expect(find.text('Edit crop'), findsOneWidget);
      expect(nameInField(tester), 'Gabi');
      expectSelected(tester, SoilNeed.wet);
      expect(find.text('05/03/2024'), findsOneWidget);
      await tapText(tester, 'Save changes');

      expect(find.text('Page below'), findsOneWidget);
      expect((await readStoredCrops()).single, {
        'devID': 's1',
        'name': 'Gabi',
        'plantedDate': '05/03/2024',
        'temperature': '25',
        'humidity': '60',
        'lightIntensity': '300',
        'soil': '560',
        'soilNeed': 'wet',
      });
    });

    testWidgets('AC13: a save with changes stores them', (tester) async {
      await openEdit(tester, crop('s1'));
      await typeName(tester, 'Kangkong');
      await tapText(tester, 'Keep it wet');
      await tapText(tester, 'Save changes');
      final stored = (await readStoredCrops()).single;
      expect(stored['name'], 'Kangkong');
      expect(stored['soilNeed'], 'wet');
      expect(stored['plantedDate'], '05/03/2024');
      expect(stored['soil'], '560');
    });

    testWidgets('AC14: a date that is not readable stays until a new date',
        (tester) async {
      await openEdit(tester, crop('s1', plantedDate: 'last week'));
      expect(find.text('last week'), findsOneWidget);
      await typeName(tester, 'Sili');
      await tapText(tester, 'Save changes');
      expect(manager.cropList.single.name, 'Sili');
      expect(manager.cropList.single.plantedDate, 'last week');

      await open(
        tester,
        CropFormPage.edit(crop: manager.cropList.single, now: now),
      );
      await openPicker(tester);
      await tapText(tester, '10');
      await tapText(tester, 'OK');
      await tapText(tester, 'Save changes');
      expect(manager.cropList.single.plantedDate, '06/10/2025');
    });

    testWidgets('AC14: a cancel of the date picker keeps the stored date',
        (tester) async {
      await openEdit(tester, crop('s1', plantedDate: '5/3/24'));
      await openPicker(tester);
      await tapText(tester, 'Cancel');
      await tapText(tester, 'Save changes');
      expect(find.text('Page below'), findsOneWidget);
      expect(manager.cropList.single.plantedDate, '5/3/24');
    });

    for (final stored in [
      '',
      '5/3/24',
      '02/30/2025',
      'last week',
      '06/16/2025',
      '01/01/2099',
    ]) {
      testWidgets('AC27: for "$stored" the date picker opens on today',
          (tester) async {
        await openEdit(tester, crop('s1', plantedDate: stored));
        final picker = await openPicker(tester);
        expect(DateUtils.dateOnly(picker.initialDate!), today);
        expect(DateUtils.dateOnly(picker.lastDate), today);
      });
    }

    testWidgets('AC27: a readable date opens the date picker on that date',
        (tester) async {
      await openEdit(tester, crop('s1'));
      final picker = await openPicker(tester);
      expect(DateUtils.dateOnly(picker.initialDate!), DateTime(2024, 5, 3));
      expect(DateUtils.dateOnly(picker.lastDate), today);
    });

    testWidgets('AC28: a long stored name saves with no change',
        (tester) async {
      final long = 'b' * 45;
      await openEdit(tester, crop('s1', name: long));
      await tapText(tester, 'Keep it wet');
      await tapText(tester, 'Save changes');
      expect(find.text('Page below'), findsOneWidget);
      expect(manager.cropList.single.name, long);
      expect(manager.cropList.single.soilNeed, SoilNeed.wet);
    });

    testWidgets('AC28: an edit of a long name has the limit', (tester) async {
      await openEdit(tester, crop('s1', name: 'b' * 45));
      await typeName(tester, 'b' * 41);
      await tapText(tester, 'Save changes');
      expect(find.text(lengthError), findsOneWidget);
      expect(manager.cropList.single.name, 'b' * 45);
      await typeName(tester, 'b' * 40);
      await tapText(tester, 'Save changes');
      expect(manager.cropList.single.name, 'b' * 40);
    });

    testWidgets('AC16: an empty stored name must get a name', (tester) async {
      await openEdit(tester, crop('s1', name: ''));
      await tapText(tester, 'Save changes');
      expect(find.text(nameError), findsOneWidget);
      expect(find.byType(CropFormPage), findsOneWidget);
      await typeName(tester, 'Okra');
      await tapText(tester, 'Save changes');
      expect(manager.cropList.single.name, 'Okra');
    });

    testWidgets('AC15: the back button changes nothing', (tester) async {
      await openEdit(tester, crop('s1'));
      await typeName(tester, 'Changed');
      await tapText(tester, 'Keep it wet');
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Page below'), findsOneWidget);
      expect(manager.cropList.single.name, 'Basil');
      expect(manager.cropList.single.soilNeed, SoilNeed.damp);
      expect((await readStoredCrops()).single['name'], 'Basil');
    });
  });

  group('Layout', () {
    setUpAll(loadAppFonts);

    for (final scale in [1.0, 2.0]) {
      testWidgets('AC23: Add has no overflow at 360x640, text x$scale',
          (tester) async {
        setPhone(tester, textScale: scale);
        await openAdd(tester);
        expectNoOverflow(tester);
        // The error text must fit too.
        await tapText(tester, 'Save crop');
        expect(find.text(nameError), findsOneWidget);
        expectNoOverflow(tester);
      });

      testWidgets('AC23: Edit has no overflow at 360x640, text x$scale',
          (tester) async {
        setPhone(tester, textScale: scale);
        await openEdit(tester, crop('s1', name: 'Kamatis ' * 5));
        expect(find.text('Save changes'), findsOneWidget);
        expectNoOverflow(tester);
      });
    }

    testWidgets('AC16: a screen reader announces the error text',
        (tester) async {
      final semantics = tester.ensureSemantics();
      await openAdd(tester);
      await tapText(tester, 'Save crop');
      final node = tester.getSemantics(find.text(nameError));
      final isLive = node.hasFlag(SemanticsFlag.isLiveRegion);
      final isAnnounced =
          tester.takeAnnouncements().any((a) => a.message == nameError);
      expect(isLive || isAnnounced, isTrue);
      semantics.dispose();
    });
  });
}
