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
}
