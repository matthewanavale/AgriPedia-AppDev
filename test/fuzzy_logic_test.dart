import 'package:agripedia/FuzzyLogic.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('temperature bands change at 10, 18, 26 and 35 degrees', () {
    expect(FuzzyLogic.getTemperatureStatus(9), contains('below 10'));
    expect(FuzzyLogic.getTemperatureStatus(10), contains('low'));
    expect(FuzzyLogic.getTemperatureStatus(18), contains('optimal'));
    expect(FuzzyLogic.getTemperatureStatus(26), contains('optimal'));
    expect(FuzzyLogic.getTemperatureStatus(35), contains('high (27'));
    expect(FuzzyLogic.getTemperatureStatus(36), contains('very high'));
  });

  test('humidity from 50 to 70 is optimal', () {
    expect(FuzzyLogic.getHumidityStatus(49), contains('below 50'));
    expect(FuzzyLogic.getHumidityStatus(50), contains('optimal'));
    expect(FuzzyLogic.getHumidityStatus(70), contains('optimal'));
    expect(FuzzyLogic.getHumidityStatus(71), contains('above 70'));
  });
}
