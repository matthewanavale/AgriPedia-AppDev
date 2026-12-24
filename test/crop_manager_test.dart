import 'dart:async';
import 'dart:convert';

import 'package:agripedia/CropManager.dart';
import 'package:agripedia/FuzzyLogic.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeSensorSource source;
  late CropDataManager manager;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    source = FakeSensorSource();
    manager = CropDataManager(source: source);
  });

  for (final need in [SoilNeed.dry, SoilNeed.wet]) {
    test('AC6: ${need.name} stays after a reading from the crop manager',
        () async {
      storeCrops([crop('s1', soil: '', soilNeed: need)]);
      await manager.loadCrops();
      source.send('s1', '2025-06-15', {'10:00:00': reading(soil: 440)});
      await pumpEventQueue();

      expect(manager.findCropByID('s1').soil, '440');
      expect(manager.findCropByID('s1').soilNeed, need);
      final stored = (await readStoredCrops()).single;
      expect(stored['soil'], '440');
      expect(stored['soilNeed'], need.name);
    });

    test('AC6: ${need.name} stays after a reading from the Dashboard page',
        () async {
      storeCrops([crop('s1', soil: '', soilNeed: need)]);
      await manager.loadCrops();
      // The same call as in lib/Dashboard.dart.
      manager.updateCropData(
        's1',
        temperature: '25',
        humidity: '60',
        lightIntensity: '300',
        soil: '440',
      );
      await pumpEventQueue();

      expect(manager.findCropByID('s1').soilNeed, need);
      final stored = (await readStoredCrops()).single;
      expect(stored['soil'], '440');
      expect(stored['soilNeed'], need.name);
    });
  }

  test('AC13: an update can change the soil need', () async {
    storeCrops([crop('s1')]);
    await manager.loadCrops();
    manager.updateCropData('s1', soilNeed: SoilNeed.wet);
    await pumpEventQueue();
    expect(manager.findCropByID('s1').soilNeed, SoilNeed.wet);
    expect((await readStoredCrops()).single['soilNeed'], 'wet');
  });

  test('AC9: a new crop shows readings without an app restart', () async {
    await manager.loadCrops();
    manager.addCrop(crop('s1', soil: ''));
    source.send('s1', '2025-06-15', {'10:00:00': reading(soil: 512)});
    await pumpEventQueue();
    expect(manager.findCropByID('s1').soil, '512');
    expect(manager.findCropByID('s1').temperature, '25');
    expect(manager.findCropByID('s1').humidity, '60');
    expect(manager.findCropByID('s1').lightIntensity, '300');
  });

  test('AC30: each crop has one active listener', () async {
    storeCrops([crop('s1'), crop('s2')]);
    await manager.loadCrops();
    expect([source.activeFor('s1'), source.activeFor('s2')], [1, 1]);

    manager.addCrop(crop('s3'));
    manager.addCrop(crop('s3'));
    await pumpEventQueue();
    expect(source.activeFor('s3'), 1);

    // The Home page loads the crops each time that it opens.
    await manager.loadCrops();
    await Future.wait([manager.loadCrops(), manager.loadCrops()]);
    expect(source.activeTotal, 3);
    expect(source.activeFor('s1'), 1);
  });

  test('AC31: a newer time and a newer date show the newest reading', () async {
    storeCrops([crop('s1', soil: '')]);
    await manager.loadCrops();
    expect(source.activeTotal, 1);

    source.send('s1', '2025-06-15', {
      '10:00:00': reading(soil: 510),
      '09:00:00': reading(soil: 490),
    });
    await pumpEventQueue();
    expect(manager.findCropByID('s1').soil, '510');

    source.send('s1', '2025-06-15', {
      '11:00:00': reading(soil: 520),
      '10:00:00': reading(soil: 510),
      '09:00:00': reading(soil: 490),
    });
    await pumpEventQueue();
    expect(manager.findCropByID('s1').soil, '520');
    expect(source.activeTotal, 1);

    source.send('s1', '2025-06-16', {'00:00:05': reading(soil: 530)});
    await pumpEventQueue();
    expect(manager.findCropByID('s1').soil, '530');
    expect(source.activeTotal, 1);
  });

  test('AC31: a read error or an unknown value does not stop the app',
      () async {
    storeCrops([crop('s1', soil: '480')]);
    await manager.loadCrops();
    expect(source.activeTotal, 1);
    source.sendError('s1');
    source.send('s1', '2025-06-15', {});
    source.send('s1', '2025-06-15', {'10:00:00': 'not a reading'});
    await pumpEventQueue();
    expect(manager.findCropByID('s1').soil, '480');

    source.send('s1', '2025-06-15', {'10:00:05': reading(soil: 500)});
    await pumpEventQueue();
    expect(manager.findCropByID('s1').soil, '500');
  });

  for (final failure in ['error', 'end']) {
    test('AC30: after an $failure of the stream, the next load connects again',
        () async {
      storeCrops([crop('s1', soil: '480'), crop('s2')]);
      await manager.loadCrops();
      failure == 'error' ? source.sendError('s1') : source.end('s1');
      await pumpEventQueue();

      await manager.loadCrops();
      await pumpEventQueue();
      expect([source.activeFor('s1'), source.activeFor('s2')], [1, 1]);
      expect([source.opened('s1'), source.opened('s2')], [2, 1]);
      source.send('s1', '2025-06-15', {'10:00:00': reading(soil: 500)});
      await pumpEventQueue();
      expect(manager.findCropByID('s1').soil, '500');

      // The new connection is good, so one more load keeps it.
      await manager.loadCrops();
      await pumpEventQueue();
      expect(source.activeFor('s1'), 1);
      expect(source.opened('s1'), 2);
    });
  }

  test('AC32: a removed crop closes its connection and stays away', () async {
    storeCrops([crop('s1'), crop('s2')]);
    await manager.loadCrops();
    expect(source.activeTotal, 2);

    source.send('s1', '2025-06-15', {'10:00:00': reading()});
    manager.removeCrop('s1');
    await pumpEventQueue();
    expect(source.activeFor('s1'), 0);
    expect(source.activeFor('s2'), 1);
    expect(manager.cropList.map((crop) => crop.devID), ['s2']);
    expect((await readStoredCrops()).map((crop) => crop['devID']), ['s2']);

    await manager.loadCrops();
    expect(source.activeFor('s1'), 0);
    expect(manager.cropList.map((crop) => crop.devID), ['s2']);
  });

  test('AC32: a load closes the connection of a crop that is not stored',
      () async {
    storeCrops([crop('s1'), crop('s2')]);
    await manager.loadCrops();
    expect(source.activeTotal, 2);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('crops', [storedCrop(crop('s2'))]);
    await manager.loadCrops();
    expect(source.activeFor('s1'), 0);
    expect(source.activeFor('s2'), 1);
  });

  test('AC32: clear and dispose close all connections', () async {
    storeCrops([crop('s1'), crop('s2')]);
    await manager.loadCrops();
    expect(source.activeTotal, 2);
    await manager.clearCrops();
    expect(source.activeTotal, 0);

    manager.addCrop(crop('s3'));
    expect(source.activeTotal, 1);
    manager.dispose();
    await pumpEventQueue();
    expect(source.activeTotal, 0);
  });

  group('damaged entries', () {
    final kamatis = storedCrop(crop('s1', name: 'Kamatis'));
    final basil = storedCrop(crop('s3', name: 'Basil'));

    /// Each damaged entry that is not JSON, or has a name, contains "Lihim".
    const damagedKinds = {
      'an empty text': '',
      'text that is not JSON': 'Lihim',
      'JSON that is not complete': '{"devID":"s2","name":"Lihim',
      'JSON null': 'null',
      'a JSON number': '42',
      'a JSON list': '["Lihim"]',
      'a missing field': '{"devID":"s2","name":"Lihim"}',
      'a field of a wrong type': '{"devID":"s2","name":"Lihim",'
          '"plantedDate":"05/03/2024","temperature":25,"humidity":"60",'
          '"lightIntensity":"300","soil":"560","soilNeed":"damp"}',
    };
    final notJson = damagedKinds['JSON that is not complete']!;
    final missingField = damagedKinds['a missing field']!;

    void store(List<String> entries) =>
        SharedPreferences.setMockInitialValues({'crops': entries});

    Future<List<String>> stored() async =>
        (await SharedPreferences.getInstance()).getStringList('crops') ?? [];

    List<String> idsOf(CropDataManager manager) =>
        manager.cropList.map((crop) => crop.devID).toList();

    // A dynamic call, so that this file also compiles on the base of the fix,
    // which has no `damagedCount`.
    int damagedCountOf(CropDataManager manager) =>
        (manager as dynamic).damagedCount as int;

    for (final MapEntry(key: kind, value: damaged) in damagedKinds.entries) {
      test('AC1: the good plants load in their order next to $kind', () async {
        store([kamatis, damaged, basil]);
        await manager.loadCrops();
        expect(idsOf(manager), ['s1', 's3']);
        expect(manager.cropList.map((c) => c.name), ['Kamatis', 'Basil']);
        expect(damagedCountOf(manager), 1);
      });
    }

    final changes = <String, (void Function(), List<String>)>{
      'an add': (
        () => manager.addCrop(crop('s4', name: 'Okra')),
        ['s1', 's3', 's4'],
      ),
      'an edit': (
        () => manager.updateCropData('s1', name: 'Talong'),
        ['s1', 's3'],
      ),
      'a delete': (() => manager.removeCrop('s1'), ['s3']),
      'a sensor reading': (
        () => source.send(
              's1',
              '2025-06-15',
              {'10:00:00': reading(soil: 440)},
            ),
        ['s1', 's3'],
      ),
    };
    for (final MapEntry(key: name, value: (change, ids)) in changes.entries) {
      test('AC2: $name keeps all damaged entries, also two with the same text',
          () async {
        store([notJson, kamatis, missingField, notJson, basil]);
        await manager.loadCrops();
        final before = manager.cropList.map((crop) => crop.toJson()).toList();
        change();
        await pumpEventQueue();

        final good = manager.cropList.map((crop) => crop.toJson()).toList();
        expect(idsOf(manager), ids);
        expect(good, isNot(before), reason: 'the change did not run');
        // The good entries are first (D5).
        final entries = await stored();
        expect(entries.take(good.length), good);
        expect(
          entries.skip(good.length),
          unorderedEquals([notJson, missingField, notJson]),
        );

        final next = CropDataManager(source: FakeSensorSource());
        await next.loadCrops();
        expect(next.cropList.map((crop) => crop.toJson()), good);
        expect(damagedCountOf(next), 3);
      });
    }

    test('AC3: repeated and simultaneous loads do not change the count',
        () async {
      store([kamatis, notJson, notJson, basil]);
      await manager.loadCrops();
      await manager.loadCrops();
      await Future.wait([for (var i = 0; i < 3; i++) manager.loadCrops()]);
      expect(idsOf(manager), ['s1', 's3']);
      expect(damagedCountOf(manager), 2);

      await manager.saveCrops();
      await Future.wait([for (var i = 0; i < 3; i++) manager.loadCrops()]);
      await manager.saveCrops();
      expect(damagedCountOf(manager), 2);
      expect(await stored(), hasLength(4));
      expect((await stored()).where((entry) => entry == notJson), hasLength(2));
    });

    test('AC3: the count follows the storage', () async {
      store([kamatis, notJson]);
      await manager.loadCrops();
      expect(damagedCountOf(manager), 1);

      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('crops');
      await manager.loadCrops();
      expect(damagedCountOf(manager), 0);
    });

    test('AC4: with only damaged entries, an added plant is saved next to them',
        () async {
      store([notJson, missingField]);
      await manager.loadCrops();
      expect(manager.cropList, isEmpty);
      expect(damagedCountOf(manager), 2);

      final okra = crop('s4', name: 'Okra');
      manager.addCrop(okra);
      await pumpEventQueue();
      expect(
        await stored(),
        unorderedEquals([okra.toJson(), notJson, missingField]),
      );
    });

    test('AC5: a crop with no soil need loads next to a damaged entry',
        () async {
      final old = jsonDecode(kamatis) as Map<String, dynamic>
        ..remove('soilNeed');
      store([notJson, jsonEncode(old)]);
      await manager.loadCrops();
      expect(idsOf(manager), ['s1']);
      expect(manager.cropList.single.name, 'Kamatis');
      expect(manager.cropList.single.soilNeed, SoilNeed.damp);
      expect(damagedCountOf(manager), 1);
    });

    test('AC6: clear removes the damaged entries from storage and memory',
        () async {
      store([kamatis, notJson]);
      await manager.loadCrops();
      expect(damagedCountOf(manager), 1);

      await manager.clearCrops();
      expect(damagedCountOf(manager), 0);
      expect(await stored(), isEmpty);

      final okra = crop('s4', name: 'Okra');
      manager.addCrop(okra);
      await pumpEventQueue();
      expect(await stored(), [okra.toJson()]);
    });

    for (final (kind, damaged) in [
      ('good entries only', <String>[]),
      ('damaged entries', damagedKinds.values.toList()),
    ]) {
      test('AC14: the log has no stored text ($kind)', () async {
        final log = <String>[];
        await runZoned(
          () async {
            store([kamatis, ...damaged, basil]);
            await manager.loadCrops();
            manager.addCrop(crop('s4', name: 'Okra'));
            source.send('s1', '2025-06-15', {'10:00:00': reading(soil: 440)});
            await pumpEventQueue();
            expect(manager.findCropByID('s1').soil, '440');
            await manager.loadCrops();
            manager.updateCropData('s1', name: 'Talong');
            manager.removeCrop('s3');
            await pumpEventQueue();
          },
          zoneSpecification: ZoneSpecification(
            print: (_, __, ___, line) => log.add(line),
          ),
        );
        expect(log, isNotEmpty, reason: 'the test did not capture the log');
        final words = RegExp('Kamatis|Basil|Okra|Talong|Lihim');
        expect(log.where(words.hasMatch), isEmpty);
      });
    }
  });
}
