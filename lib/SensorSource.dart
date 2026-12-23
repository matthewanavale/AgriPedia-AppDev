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

/// Empty code: the build step adds the behavior.
class FirebaseSensorSource implements SensorSource {
  FirebaseSensorSource({DatabaseReference Function(String path)? ref})
      : ref = ref ?? _firebaseRef;

  final DatabaseReference Function(String path) ref;

  static DatabaseReference _firebaseRef(String path) =>
      FirebaseDatabase.instance.ref(path);

  @override
  Stream<Object?> watchNewestDate(String deviceId) => const Stream.empty();

  @override
  Future<bool> hasData(String deviceId) async => false;
}

/// True if [code] is a valid Firebase key.
/// Empty code: the build step adds the behavior.
bool isSensorCode(String? code) => false;
