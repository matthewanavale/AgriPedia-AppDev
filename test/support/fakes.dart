import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:agripedia/CropData.dart';
import 'package:agripedia/CropManager.dart';
import 'package:agripedia/FuzzyLogic.dart';
import 'package:agripedia/SensorSource.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A sensor source with no Firebase. It counts the active listeners.
class FakeSensorSource implements SensorSource {
  final Map<String, List<StreamController<Object?>>> _active = {};

  final Map<String, int> _opened = {};

  /// The device IDs of the scan checks, in order.
  final List<String> checks = [];

  /// The answer to a scan check.
  Future<bool> Function(String deviceId) onCheck = (_) async => true;

  int activeFor(String deviceId) => _active[deviceId]?.length ?? 0;

  /// The number of connections since the start, open or closed.
  int opened(String deviceId) => _opened[deviceId] ?? 0;

  int get activeTotal =>
      _active.values.fold(0, (total, list) => total + list.length);

  @override
  Stream<Object?> watchNewestDate(String deviceId) {
    late final StreamController<Object?> controller;
    controller = StreamController<Object?>(
      onListen: () {
        _active.putIfAbsent(deviceId, () => []).add(controller);
        _opened[deviceId] = opened(deviceId) + 1;
      },
      onCancel: () => _active[deviceId]?.remove(controller),
    );
    return controller.stream;
  }

  @override
  Future<bool> hasData(String deviceId) {
    checks.add(deviceId);
    return onCheck(deviceId);
  }

  /// Sends the newest date with its readings, a map of time to reading.
  void send(String deviceId, String date, Map<String, Object?> readings) {
    for (final controller in [...?_active[deviceId]]) {
      controller.add({date: readings});
    }
  }

  void sendError(String deviceId) {
    for (final controller in [...?_active[deviceId]]) {
      controller.addError(Exception('fake read error'));
    }
  }

  /// Ends the stream of each listener.
  void end(String deviceId) {
    for (final controller in [...?_active[deviceId]]) {
      controller.close();
    }
  }
}

/// One reading in the form that the sensor writes.
Map<String, Object?> reading({
  Object soil = 560,
  Object temp = 25,
  Object humidity = 60,
  Object light = 300,
}) =>
    {
      'temp': temp,
      'humidity': humidity,
      'light_intensity': light,
      'soil': soil,
    };

/// The raw sensor number for a soil percent.
int rawSoil(int percent) => 200 + percent * 6;

CropData crop(
  String devID, {
  String name = 'Basil',
  String plantedDate = '05/03/2024',
  String temperature = '25',
  String humidity = '60',
  String lightIntensity = '300',
  String soil = '560',
  SoilNeed soilNeed = SoilNeed.damp,
}) =>
    CropData(
      devID: devID,
      name: name,
      plantedDate: plantedDate,
      temperature: temperature,
      humidity: humidity,
      lightIntensity: lightIntensity,
      soil: soil,
      soilNeed: soilNeed,
    );

/// The stored JSON of a crop. It does not use `CropData.toJson`, so that a
/// test of the load does not depend on the save.
String storedCrop(CropData crop) => jsonEncode({
      'devID': crop.devID,
      'name': crop.name,
      'plantedDate': crop.plantedDate,
      'temperature': crop.temperature,
      'humidity': crop.humidity,
      'lightIntensity': crop.lightIntensity,
      'soil': crop.soil,
      'soilNeed': crop.soilNeed.name,
    });

void storeCrops(List<CropData> crops) => SharedPreferences.setMockInitialValues(
      {'crops': crops.map(storedCrop).toList()},
    );

/// The crops in storage, as decoded JSON.
Future<List<Map<String, dynamic>>> readStoredCrops() async {
  final prefs = await SharedPreferences.getInstance();
  return (prefs.getStringList('crops') ?? [])
      .map((json) => jsonDecode(json) as Map<String, dynamic>)
      .toList();
}

/// Loads the fonts of the app. The default test font is wider.
Future<void> loadAppFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  const fonts = {
    'Inter': ['Inter-Black', 'Inter-Medium', 'Inter-SemiBold'],
    'Lato': ['Lato-Bold', 'Lato-Regular'],
  };
  for (final font in fonts.entries) {
    final loader = FontLoader(font.key);
    for (final file in font.value) {
      final bytes = File('fonts/$file.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }
}

/// Sets the phone size in dp, and the text size.
void setPhone(
  WidgetTester tester, {
  Size size = const Size(360, 640),
  double textScale = 1,
}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
}

/// The app around [home], with the crop manager. The default font is Inter for
/// the layout tests. The real app has a different default font.
Widget testApp(
  CropDataManager manager,
  Widget home, {
  GlobalKey<NavigatorState>? navigatorKey,
  String fontFamily = 'Inter',
}) =>
    ChangeNotifierProvider<CropDataManager>.value(
      value: manager,
      child: MaterialApp(
        theme: ThemeData(fontFamily: fontFamily),
        navigatorKey: navigatorKey,
        home: home,
      ),
    );

/// Checks the layout of all widgets, also those that are scrolled out of view.
/// A row or column that is too small, or a text that is cut, is a failure.
void expectNoOverflow(WidgetTester tester) {
  expect(tester.takeException(), isNull);
  final problems = <String>[];
  void visit(RenderObject node) {
    if (node is RenderFlex && node.toStringShort().contains('OVERFLOWING')) {
      problems.add('overflow: ${node.debugCreator}');
    }
    if (node is RenderParagraph && node.hasSize) {
      final needed = node.getMaxIntrinsicHeight(node.size.width);
      if (needed > node.size.height + 0.5) {
        problems.add('cut text: "${node.text.toPlainText()}"');
      }
    }
    node.visitChildren(visit);
  }

  visit(tester.binding.rootElement!.renderObject!);
  expect(problems, isEmpty);
}

/// Checks that a text shows in full: it has no "…".
void expectInFull(WidgetTester tester, String text) {
  final finder = find.textContaining(text);
  expect(finder, findsWidgets, reason: '"$text" does not show');
  for (final element in finder.evaluate()) {
    final paragraph = find
        .descendant(
          of: find.byElementPredicate((e) => e == element),
          matching: find.byType(RichText),
          matchRoot: true,
        )
        .evaluate()
        .first
        .renderObject! as RenderParagraph;
    final full = TextPainter(
      text: paragraph.text,
      textDirection: paragraph.textDirection,
      textScaler: paragraph.textScaler,
    )..layout(maxWidth: paragraph.size.width);
    expect(
      paragraph.size.height,
      greaterThanOrEqualTo(full.height - 0.5),
      reason: '"$text" is cut',
    );
    full.dispose();
  }
}
