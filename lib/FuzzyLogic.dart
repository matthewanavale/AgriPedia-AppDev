import 'package:flutter/material.dart' show IconData, Icons;

/// How a plant likes its soil: the answer to the soil question.
/// [low] and [high] are the limits of the good range, in soil percent.
enum SoilNeed {
  dry(20, 40, 'Let it dry out', 'Cactus, aloe, rosemary'),
  damp(50, 70, 'Keep it damp', 'Tomato, chili, eggplant'),
  wet(70, 90, 'Keep it wet', 'Kangkong, gabi');

  const SoilNeed(this.low, this.high, this.label, this.examples);

  final int low;
  final int high;
  final String label;
  final String examples;

  /// Crops of older app versions have no soil need. They load as [damp].
  static SoilNeed fromStored(Object? value) => SoilNeed.values.firstWhere(
        (need) => need.name == value,
        orElse: () => SoilNeed.damp,
      );
}

/// The words that compare the soil percent with the good range.
enum SoilResult {
  noReading(
    'No reading yet',
    'Check that the sensor is on.',
    Icons.question_mark,
  ),
  tooDry('Too dry', 'Water now.', Icons.water_drop),
  aLittleDry('A little dry', 'Water lightly.', Icons.water_drop),
  good('Good', 'No need to water.', Icons.check),
  aLittleWet('A little wet', 'Wait before you water again.', Icons.waves),
  tooWet('Too wet', 'Stop watering. Let the soil drain.', Icons.waves);

  const SoilResult(this.label, this.advice, this.icon);

  final String label;
  final String advice;
  final IconData icon;
}

class FuzzyLogic {
  /// The raw soil number as a whole percent from 0 to 100. Null if [raw] is
  /// not a valid number.
  static int? soilPercent(String raw) {
    final value = double.tryParse(raw);
    if (value == null || !value.isFinite) return null;
    final percent = (value - 200) / 600 * 100;
    return percent.clamp(0, 100).round();
  }

  static SoilResult soilResult(String raw, SoilNeed need) {
    final percent = soilPercent(raw);
    if (percent == null) return SoilResult.noReading;
    if (percent < need.low - 10) return SoilResult.tooDry;
    if (percent < need.low) return SoilResult.aLittleDry;
    if (percent <= need.high) return SoilResult.good;
    if (percent <= need.high + 10) return SoilResult.aLittleWet;
    return SoilResult.tooWet;
  }

  /// The raw temperature, humidity, or light text, rounded to a whole number.
  /// Null if [raw] is not a valid number.
  static int? wholeReading(String raw) {
    final value = double.tryParse(raw);
    if (value == null || !value.isFinite) return null;
    return value.round();
  }

  static String getHumidityRecommendation(int humidity) {
    if (humidity < 50) {
      return 'Start misting or spraying water.';
    } else if (humidity >= 50 && humidity <= 70) {
      return 'No need to add or reduce moisture';
    } else {
      return 'Reduce misting or spraying to lower humidity.';
    }
  }

  static String getHumidityStatus(int humidity) {
    if (humidity < 50) {
      return 'Humidity is below 50%.';
    } else if (humidity >= 50 && humidity <= 70) {
      return 'Humidity is within the optimal range (50-70%).';
    } else {
      return 'Humidity is above 70%.';
    }
  }


  static String getLightRecommendation(int lightIntensity) {
    if (lightIntensity <= 150) {
      return 'Consider increasing exposure to sunlight.';
    } else if (lightIntensity < 280) {
      return 'Maintain current lighting level.';
    } else if (lightIntensity >= 280 && lightIntensity <= 350) {
      return 'No lighting adjustments needed.';
    } else if (lightIntensity > 350 && lightIntensity <= 450) {
      return 'Reduce exposure to direct sunlight.';
    } else {
      return 'Move the plants to a shaded area.';
    }
  }

  static String getLightStatus(int lightIntensity) {
    if (lightIntensity <= 150) {
      return 'Light intensity is low.';
    } else if (lightIntensity < 280) {
      return 'Light intensity is moderate.';
    } else if (lightIntensity >= 280 && lightIntensity <= 350) {
      return 'Light intensity is optimal.';
    } else if (lightIntensity > 350 && lightIntensity <= 450) {
      return 'Light intensity is high.';
    } else {
      return 'Light intensity is very high.';
    }
  }


  static String getTemperatureStatus(int temperature) {
    if (temperature < 10) {
      return "Temperature is below 10°C.";
    } else if (temperature >= 10 && temperature < 18) {
      return "Temperature is low (10°C - 17°C).";
    } else if (temperature >= 18 && temperature <= 26) {
      return "Temperature is optimal (18°C - 26°C).";
    } else if (temperature > 26 && temperature <= 35) {
      return "Temperature is high (27°C - 35°C).";
    } else {
      return "Temperature is very high (above 35°C).";
    }
  }

  static String getTemperatureRecommendation(int temperature) {
    if (temperature < 10) {
      return "Move the plant to a warmer location.";
    } else if (temperature >= 10 && temperature < 18) {
      return "Ensure the plant is in a draft-free area.";
    } else if (temperature >= 18 && temperature <= 26) {
      return "Temperature is optimal.";
    } else if (temperature > 26 && temperature <= 35) {
      return "Provide shade/move the plant to a cooler spot.";
    } else {
      return "Move the plant to a significantly cooler location.";
    }
  }
}
