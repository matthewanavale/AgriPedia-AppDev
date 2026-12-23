import 'dart:async';

import 'package:agripedia/SensorSource.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_test/flutter_test.dart';

/// A database node with no Firebase. It records each query and each read.
class _FakeNode implements DatabaseReference {
  _FakeNode(this.data, this.log);

  final Object? data;
  final List<String> log;

  @override
  Query orderByKey() {
    log.add('orderByKey');
    return this;
  }

  @override
  Query limitToFirst(int limit) {
    log.add('limitToFirst($limit)');
    return this;
  }

  @override
  Query limitToLast(int limit) {
    log.add('limitToLast($limit)');
    return this;
  }

  @override
  Future<DataSnapshot> get() async {
    log.add('get');
    return _FakeSnapshot(data);
  }

  @override
  Stream<DatabaseEvent> get onValue {
    log.add('onValue');
    return Stream.value(_FakeEvent(_FakeSnapshot(data)));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSnapshot implements DataSnapshot {
  _FakeSnapshot(this.value);

  @override
  final Object? value;

  @override
  bool get exists => value != null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeEvent implements DatabaseEvent {
  _FakeEvent(this.snapshot);

  @override
  final DataSnapshot snapshot;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const newest = {
    '2025-06-15': {
      '10:00:00': {'soil': 560},
    },
  };

  late List<String> log;
  late List<String> paths;

  FirebaseSensorSource sourceWith(Object? data) => FirebaseSensorSource(
        ref: (path) {
          paths.add(path);
          return _FakeNode(data, log);
        },
      );

  setUp(() {
    log = [];
    paths = [];
  });

  test('AC26: the scan check asks for one child of the sensor node', () async {
    expect(await sourceWith(newest).hasData('sensor-1'), isTrue);
    expect(paths, ['sensor-1']);
    expect(log.where((entry) => entry != 'orderByKey'), [
      'limitToFirst(1)',
      'get',
    ]);
  });

  test('AC11: the scan check tells a sensor with data from one without',
      () async {
    expect(await sourceWith(newest).hasData('sensor-1'), isTrue);
    expect(await sourceWith(null).hasData('sensor-1'), isFalse);
  });

  test('AC30: a live connection is one listener on the newest date', () async {
    final events =
        await sourceWith(newest).watchNewestDate('sensor-1').toList();
    expect(events, [newest]);
    expect(paths, ['sensor-1']);
    expect(log, ['orderByKey', 'limitToLast(1)', 'onValue']);
  });

  test('AC11: a sensor code is a valid Firebase key', () {
    for (final code in [
      'nodemCU-board-tomato',
      'A1',
      'sensor 1',
      'halaman-ñ'
    ]) {
      expect(isSensorCode(code), isTrue, reason: '"$code"');
    }
    for (final code in [
      null,
      '',
      'a.b',
      'a#b',
      r'a$b',
      'a[b',
      'a]b',
      'https://example.com/a',
      'a\nb',
      'a\u0000b',
      'a\u007fb',
    ]) {
      expect(isSensorCode(code), isFalse, reason: '"$code"');
    }
  });
}
