// crop_data.dart
import 'dart:convert';
import 'FuzzyLogic.dart';

class CropData {
  String devID;
  String name;
  String plantedDate;
   String temperature;
  String humidity;
  String lightIntensity;
  String soil;
  SoilNeed soilNeed;

  CropData({
    required this.devID,
    required this.name,
    required this.plantedDate,
    required this.temperature,
    required this.humidity,
    required this.lightIntensity,
    required this.soil,
    this.soilNeed = SoilNeed.damp,
  });

  // Convert a CropData object into a map.
  Map<String, dynamic> toMap() {
    return {
      'devID': devID,
      'name': name,
      'plantedDate': plantedDate,
       'temperature': temperature,
      'humidity': humidity,
      'lightIntensity': lightIntensity,
      'soil': soil,
      'soilNeed': soilNeed.name,
    };
  }

  // Convert a map into a CropData object.
  factory CropData.fromMap(Map<String, dynamic> map) {
    return CropData(
      devID: map['devID'],
      name: map['name'],
      plantedDate: map['plantedDate'],
      temperature: map['temperature'],
      humidity: map['humidity'],
      lightIntensity: map['lightIntensity'],
      soil: map['soil'],
      soilNeed: SoilNeed.fromStored(map['soilNeed']),
    );
  }

  // Convert a CropData object into a JSON string.
  String toJson() => jsonEncode(toMap());

  // Convert a JSON string into a CropData object.
  factory CropData.fromJson(String source) => CropData.fromMap(jsonDecode(source));

  // Override toString method
  @override
  String toString() {
    return 'CropData(devID: $devID, name: $name, plantedDate: $plantedDate, temperature: $temperature, humidity: $humidity, lightIntensity: $lightIntensity, soil: $soil, soilNeed: ${soilNeed.name})';
  }
}
