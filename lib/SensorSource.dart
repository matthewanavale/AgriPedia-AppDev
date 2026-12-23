// ignore_for_file: file_names
import 'package:firebase_database/firebase_database.dart';

/// Reads the sensor data.
abstract class SensorSource {
  /// Sends a map with one entry, `{<newest date>: {<time>: <reading>}}`, each
  /// time the newest date of the sensor changes. Sends null when the sensor has
  /// no data.
  Stream<Object?> watchNewestDate(String deviceId);

  /// True if the sensor node has data. Reads one child of the node only.
  Future<bool> hasData(String deviceId);
}

/// Reads the sensor data from Firebase, at `<deviceId>/<date>/<time>`.
class FirebaseSensorSource implements SensorSource {
  FirebaseSensorSource({DatabaseReference Function(String path)? ref})
      : ref = ref ?? _firebaseRef;

  final DatabaseReference Function(String path) ref;

  static DatabaseReference _firebaseRef(String path) =>
      FirebaseDatabase.instance.ref(path);

  @override
  Stream<Object?> watchNewestDate(String deviceId) => ref(deviceId)
      .orderByKey()
      .limitToLast(1)
      .onValue
      .map((event) => event.snapshot.value);

  @override
  Future<bool> hasData(String deviceId) async =>
      (await ref(deviceId).limitToFirst(1).get()).exists;
}

/// True if [code] is a valid Firebase key.
bool isSensorCode(String? code) =>
    code != null &&
    code.isNotEmpty &&
    !code.contains(RegExp(r'[.#$\[\]/\x00-\x1f\x7f]'));
