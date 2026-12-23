import 'package:agripedia/AnalysisPage.dart';
import 'package:agripedia/CropData.dart';
import 'package:agripedia/CropFormPage.dart';
import 'package:agripedia/CropManager.dart';
import 'package:agripedia/FuzzyLogic.dart';
import 'package:agripedia/widgets/crop_cards.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

void main() {
  late FakeSensorSource source;
  late CropDataManager manager;

  setUpAll(loadAppFonts);
  setUp(() {
    source = FakeSensorSource();
    manager = CropDataManager(source: source);
  });

  Future<void> openAnalysis(WidgetTester tester, List<CropData> crops) async {
    storeCrops(crops);
    await manager.loadCrops();
    await tester.pumpWidget(testApp(manager, const Analysis()));
    await tester.pumpAndSettle();
  }

  Finder picture(String asset) => find.byWidgetPredicate((widget) {
        if (widget is! SvgPicture) return false;
        final loader = widget.bytesLoader;
        return loader is SvgAssetLoader && loader.assetName == asset;
      });

  testWidgets('AC13: the edit icon opens the Edit screen of that crop',
      (tester) async {
    await openAnalysis(tester, [
      crop('s1', name: 'Aloe', soilNeed: SoilNeed.dry),
      crop('s2', name: 'Gabi', soilNeed: SoilNeed.wet),
    ]);
    await tester.tap(picture('assets/Analysis-edit.svg').at(1));
    await tester.pumpAndSettle();
    expect(find.byType(CropFormPage), findsOneWidget);
    expect(find.text('Edit crop'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Gabi'), findsOneWidget);
  });

  testWidgets('AC20: each crop shows the leaf icon, for every sensor ID',
      (tester) async {
    await openAnalysis(tester, [
      crop('nodemCU-board-tomato'),
      crop('nodemCU-board-chili'),
      crop('sensor-3'),
    ]);
    expect(find.byType(LeafIcon), findsNWidgets(3));
    expect(find.byType(Image), findsNothing);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('AC29: the card fits 360 dp, text x$scale', (tester) async {
      final semantics = tester.ensureSemantics();
      setPhone(tester, textScale: scale);
      final longName = 'Kamatis sa tabi ng bakod'.padRight(40, 'x');
      await openAnalysis(tester, [crop('s1', name: longName)]);
      expectNoOverflow(tester);
      final name = tester.widget<Text>(find.text(longName));
      expect(name.maxLines, 1);
      expect(name.overflow, TextOverflow.ellipsis);
      expect(find.bySemanticsLabel(RegExp(longName)), findsWidgets);
      semantics.dispose();
    });
  }

  testWidgets('AC32: the trash icon removes the crop and its connection',
      (tester) async {
    await openAnalysis(tester, [crop('s1')]);
    expect(source.activeFor('s1'), 1);
    await tester.tap(picture('assets/Analysis-trash.svg'));
    await tester.pumpAndSettle();
    expect(
      find.text('Are you sure you want to delete this item?'),
      findsOneWidget,
    );
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    expect(source.activeFor('s1'), 0);
    expect(manager.cropList, isEmpty);
    expect(await readStoredCrops(), isEmpty);
  });
}
