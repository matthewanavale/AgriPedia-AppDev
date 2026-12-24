import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:logger/logger.dart';
import 'CropData.dart';
import 'FuzzyLogic.dart';
import 'SensorSource.dart';

class CropDataManager extends ChangeNotifier {
  List<CropData> cropList = [];

  /// The stored entries that cannot be read, with their text unchanged.
  List<String> _damagedEntries = [];

  /// The number of stored entries that cannot be read.
  int get damagedCount => _damagedEntries.length;

  // The log must not contain the text of a stored entry. Error messages can
  // include that text, so log only the type of an error.
  final Logger logger = Logger();
  final SensorSource _source;

  /// One live connection for each sensor ID.
  final Map<String, StreamSubscription<Object?>> _connections = {};

  /// The sensor IDs whose connection had an error or ended.
  final Set<String> _failed = {};

  CropDataManager({SensorSource? source})
      : _source = source ?? FirebaseSensorSource();

  // CropDataManager() {
  //   _init();
  // }
  //
  // Future<void> _init() async {
  //   await loadCrops();
  //   //_initializeFirebaseListeners();
  // }

  /// Connects each crop that has no connection, and closes the connections of
  /// the sensors that are not in the list.
  void _syncConnections() {
    final ids = cropList.map((crop) => crop.devID).toSet();
    for (final id in _connections.keys.toList()) {
      if (!ids.contains(id)) _disconnect(id);
    }
    for (final id in ids) {
      _connections.putIfAbsent(
        id,
        () => _source.watchNewestDate(id).listen(
              (data) => _onNewestDate(id, data),
              onError: (Object e) {
                logger.e("Error reading sensor $id: ${e.runtimeType}");
                _failed.add(id);
              },
              onDone: () => _failed.add(id),
            ),
      );
    }
  }

  void _disconnect(String id) {
    _failed.remove(id);
    _connections.remove(id)?.cancel();
  }

  /// Keeps the newest reading of [data], `{<date>: {<time>: <reading>}}`.
  void _onNewestDate(String cropID, Object? data) {
    if (data is! Map || data.isEmpty) return;
    final date = _lastKey(data);
    final times = data[date];
    if (times is! Map || times.isEmpty) return;
    final time = _lastKey(times);
    _updateCropDataFromLiveData(cropID, date, time, times[time].toString());
  }

  /// The last key, sorted as text.
  String _lastKey(Map map) => (map.keys.cast<String>().toList()..sort()).last;

  void _updateCropDataFromLiveData(String cropID, String date, String time, String liveData) {
    try {
      liveData = liveData.replaceAll(RegExp(r'[\{\}]'), ''); // Remove curly braces
      List<String> keyValuePairs = liveData.split(',');
      Map<String, String> dataMap = {};

      for (String pair in keyValuePairs) {
        List<String> keyValue = pair.split(':');
        String key = keyValue[0].trim();
        String value = keyValue[1].trim();
        dataMap[key] = value;
      }

      String temperature = dataMap['temp'] ?? 'N/A';
      String humidity = dataMap['humidity'] ?? 'N/A';
      String lightIntensity = dataMap['light_intensity'] ?? 'N/A';
      String soil = dataMap['soil'] ?? 'N/A';

      updateCropData(
        cropID,
        temperature: temperature,
        humidity: humidity,
        lightIntensity: lightIntensity,
        soil: soil,
      );

      logger.d("Updated CropData for $cropID");
    } catch (e) {
      logger.e("Error parsing live data: ${e.runtimeType}");
    }
  }

  CropData findCropByID(String devID) {
    return cropList.firstWhere(
          (crop) => crop.devID == devID,
      orElse: () => CropData(
        devID: '',
        name: '',
        plantedDate: '',
        temperature: '',
        humidity: '',
        lightIntensity: '',
        soil: '',
      ),
    );
  }

  void updateCropData(String devID, {String? name, String? plantedDate, String? status, String? condition, String? temperature, String? humidity, String? lightIntensity, String? soil, SoilNeed? soilNeed}) {
    final cropToUpdate = findCropByID(devID);
    if (cropToUpdate.devID.isNotEmpty) {
      cropToUpdate.name = name ?? cropToUpdate.name;
      cropToUpdate.plantedDate = plantedDate ?? cropToUpdate.plantedDate;
      cropToUpdate.temperature = temperature ?? cropToUpdate.temperature;
      cropToUpdate.humidity = humidity ?? cropToUpdate.humidity;
      cropToUpdate.lightIntensity = lightIntensity ?? cropToUpdate.lightIntensity;
      cropToUpdate.soil = soil ?? cropToUpdate.soil;
      cropToUpdate.soilNeed = soilNeed ?? cropToUpdate.soilNeed;
      saveCrops();
      notifyListeners();
    }
  }

  void addCrop(CropData crop, {bool notify = true}) {
    if (!cropList.any((element) => element.devID == crop.devID)) {
      cropList.add(crop);
      logger.d('Added crop with ID: ${crop.devID}');
      saveCrops();
      _syncConnections();
      if (notify) notifyListeners();
    } else {
      logger.w('Crop with ID ${crop.devID} already exists.');
    }
  }

  List<CropData> getCropList() {
    return cropList;
  }

  void removeCrop(String cropId) {
    cropList.removeWhere((crop) => crop.devID == cropId);
    _syncConnections();
    saveCrops();
    notifyListeners();
    logger.d('Removed crop with ID: $cropId');
  }

  Future<void> loadCrops() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    List<String>? cropsData = prefs.getStringList('crops');
    if (cropsData != null) {
      final good = <CropData>[];
      final damaged = <String>[];
      for (final entry in cropsData) {
        try {
          good.add(CropData.fromJson(entry));
        } catch (e) {
          // Also catches errors: a missing field throws a TypeError.
          damaged.add(entry);
          logger.w('Could not read a stored crop: ${e.runtimeType}');
        }
      }
      cropList = good;
      _damagedEntries = damaged;
      logger.d('Loaded crops from SharedPreferences: ${good.length} good, ${damaged.length} damaged');
    } else {
      cropList = [];
      _damagedEntries = [];
      logger.d('No crops found in SharedPreferences.');
    }
    notifyListeners();
    // A failed connection can be dead, so each load replaces it.
    _failed.toList().forEach(_disconnect);
    _syncConnections();
  }


  Future<void> saveCrops() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    List<String> cropsData = [
      ...cropList.map((crop) => crop.toJson()),
      ..._damagedEntries,
    ];
    await prefs.setStringList('crops', cropsData);
    logger.d('Saved crops to SharedPreferences: ${cropsData.length} entries');
  }

  Future<void> clearCrops() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    cropList = [];
    _damagedEntries = [];
    _syncConnections();
    notifyListeners();
    logger.d('Cleared all crops from SharedPreferences and memory.');
  }

  @override
  void dispose() {
    for (final connection in _connections.values) {
      connection.cancel();
    }
    _connections.clear();
    super.dispose();
  }
}
