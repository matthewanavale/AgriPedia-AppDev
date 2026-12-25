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

  (String, String) temperatureWords(int value) => (
        FuzzyLogic.getTemperatureStatus(value),
        FuzzyLogic.getTemperatureRecommendation(value),
      );
  (String, String) humidityWords(int value) => (
        FuzzyLogic.getHumidityStatus(value),
        FuzzyLogic.getHumidityRecommendation(value),
      );
  (String, String) lightWords(int value) => (
        FuzzyLogic.getLightStatus(value),
        FuzzyLogic.getLightRecommendation(value),
      );

  for (final raw in ['', 'N/A', 'null', 'nan', 'NaN', 'Infinity', 'abc']) {
    test('AC1: the text "$raw" is a missing reading', () {
      expect(FuzzyLogic.wholeReading(raw), isNull);
    });
  }

  const optimalTemperature = (
    'Temperature is optimal (18°C - 26°C).',
    'Temperature is optimal.',
  );
  const highTemperature = (
    'Temperature is high (27°C - 35°C).',
    'Provide shade/move the plant to a cooler spot.',
  );
  const lowHumidity = (
    'Humidity is below 50%.',
    'Start misting or spraying water.',
  );
  const optimalHumidity = (
    'Humidity is within the optimal range (50-70%).',
    'No need to add or reduce moisture',
  );
  const lowLight = (
    'Light intensity is low.',
    'Consider increasing exposure to sunlight.',
  );
  const moderateLight = (
    'Light intensity is moderate.',
    'Maintain current lighting level.',
  );
  const optimalLight = (
    'Light intensity is optimal.',
    'No lighting adjustments needed.',
  );
  const highLight = (
    'Light intensity is high.',
    'Reduce exposure to direct sunlight.',
  );
  const veryHighLight = (
    'Light intensity is very high.',
    'Move the plants to a shaded area.',
  );

  for (final (kind, raw, rounded, wordsFor, words) in [
    ('temperature', '25.5', 26, temperatureWords, optimalTemperature),
    ('temperature', '26.4', 26, temperatureWords, optimalTemperature),
    ('temperature', '26.5', 27, temperatureWords, highTemperature),
    ('humidity', '49.4', 49, humidityWords, lowHumidity),
    ('humidity', '49.5', 50, humidityWords, optimalHumidity),
    ('light', '350.4', 350, lightWords, optimalLight),
    ('light', '350.5', 351, lightWords, highLight),
  ]) {
    test('AC3: $kind $raw gives the advice for $rounded', () {
      final value = FuzzyLogic.wholeReading(raw);
      expect(value, rounded);
      expect(wordsFor(value!), words);
    });
  }

  const coldTemperature = (
    'Temperature is below 10°C.',
    'Move the plant to a warmer location.',
  );

  test('AC4: the reading 0 is valid and gives the advice for 0', () {
    final value = FuzzyLogic.wholeReading('0');
    expect(value, 0);
    expect(temperatureWords(value!), coldTemperature);
    expect(humidityWords(value), lowHumidity);
    expect(lightWords(value), lowLight);
  });

  test('AC4: temperature -1.5 gives the advice for below 10', () {
    final value = FuzzyLogic.wholeReading('-1.5');
    // A half rounds away from zero (D2).
    expect(value, -2);
    expect(temperatureWords(value!), coldTemperature);
  });

  for (final value in [151, 200, 201, 240, 279]) {
    test('AC5: light $value is moderate', () {
      expect(lightWords(value), moderateLight);
    });
  }

  for (final (value, words) in [
    (150, lowLight),
    (280, optimalLight),
    (350, optimalLight),
    (351, highLight),
    (450, highLight),
    (451, veryHighLight),
  ]) {
    test('AC6: light $value keeps its words', () {
      expect(lightWords(value), words);
    });
  }
}
