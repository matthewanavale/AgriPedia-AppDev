import 'dart:convert';

import 'package:agripedia/CropData.dart';
import 'package:agripedia/FuzzyLogic.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

void main() {
  // The exact JSON of the app version before `soilNeed`.
  const oldCrop = '{"devID":"nodemCU-board-tomato","name":"Kamatis",'
      '"plantedDate":"05/03/2024","temperature":"27","humidity":"61",'
      '"lightIntensity":"310","soil":"512"}';

  test('AC4: a crop of an older version loads as damp with all its values', () {
    final loaded = CropData.fromJson(oldCrop);
    expect(loaded.devID, 'nodemCU-board-tomato');
    expect(loaded.name, 'Kamatis');
    expect(loaded.plantedDate, '05/03/2024');
    expect(loaded.temperature, '27');
    expect(loaded.humidity, '61');
    expect(loaded.lightIntensity, '310');
    expect(loaded.soil, '512');
    expect(loaded.soilNeed, SoilNeed.damp);
  });

  for (final value in [null, 'swamp', '', 42]) {
    test('AC5: the soil need ${jsonEncode(value)} loads as damp', () {
      final map = jsonDecode(oldCrop) as Map<String, dynamic>;
      map['soilNeed'] = value;
      expect(CropData.fromJson(jsonEncode(map)).soilNeed, SoilNeed.damp);
    });
  }

  for (final need in SoilNeed.values) {
    test('AC6: ${need.name} keeps its value after a save and a load', () {
      final saved = crop('sensor-1', soilNeed: need).toJson();
      expect(jsonDecode(saved), {
        'devID': 'sensor-1',
        'name': 'Basil',
        'plantedDate': '05/03/2024',
        'temperature': '25',
        'humidity': '60',
        'lightIntensity': '300',
        'soil': '560',
        'soilNeed': need.name,
      });
      expect(CropData.fromJson(saved).soilNeed, need);
    });
  }
}
