import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_svg/svg.dart';
import 'CropData.dart';
import 'WeatherPage.dart';
import 'AddCrop.dart';
import 'CropManager.dart';
import 'package:provider/provider.dart';
import 'FuzzyLogic.dart';
import 'main.dart';
import 'widgets/crop_cards.dart';




class MyHomePage extends StatefulWidget {
  final Widget? weatherCard;
  final Future<void> Function({required String title, required String body})?
      notify;

  const MyHomePage({Key? key, this.weatherCard, this.notify}) : super(key: key);

  @override
  State<MyHomePage> createState() => Home();
}

class Home extends State<MyHomePage> {
  // The task list and the page both scroll, so the list has its own controller.
  final _taskScroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadCrops();
  }

  @override
  void dispose() {
    _taskScroll.dispose();
    super.dispose();
  }

  void _checkConditions() {
    final cropDataManager = context.read<CropDataManager>();
    final crops = cropDataManager.cropList;

    // A missing reading has no status, so it sends no alert.
    for (var crop in crops) {
      final temperature = FuzzyLogic.wholeReading(crop.temperature);
      final temperatureStatus =
          temperature == null ? '' : FuzzyLogic.getTemperatureStatus(temperature);

      if (temperatureStatus.contains('High')) {
        _showNotification(
          title: 'High Temperature Alert',
          body: 'The temperature for ${crop.name.isNotEmpty ? crop.name : crop.devID} is too high!',
        );
      } else if (temperatureStatus.contains('Low')) {
        _showNotification(
          title: 'Low Temperature Alert',
          body: 'The temperature for ${crop.name.isNotEmpty ? crop.name : crop.devID} is too low!',
        );
      }

      final humidity = FuzzyLogic.wholeReading(crop.humidity);
      final humidityStatus =
          humidity == null ? '' : FuzzyLogic.getHumidityStatus(humidity);

      if (humidityStatus.contains('High')) {
        _showNotification(
          title: 'High Humidity Alert',
          body: 'The humidity for ${crop.name.isNotEmpty ? crop.name : crop.devID} is too high!',
        );
      } else if (humidityStatus.contains('Low')) {
        _showNotification(
          title: 'Low Humidity Alert',
          body: 'The humidity for ${crop.name.isNotEmpty ? crop.name : crop.devID} is too low!',
        );
      }

      final lightIntensity = FuzzyLogic.wholeReading(crop.lightIntensity);
      final lightIntensityStatus =
          lightIntensity == null ? '' : FuzzyLogic.getLightStatus(lightIntensity);

      if (lightIntensityStatus.contains('High')) {
        _showNotification(
          title: 'High Light Intensity Alert',
          body: 'The light intensity for ${crop.name.isNotEmpty ? crop.name : crop.devID} is too high!',
        );
      } else if (lightIntensityStatus.contains('Low')) {
        _showNotification(
          title: 'Low Light Intensity Alert',
          body: 'The light intensity for ${crop.name.isNotEmpty ? crop.name : crop.devID} is too low!',
        );
      }
    }
  }

  Future<void> _showNotification({required String title, required String body}) async {
    final notify = widget.notify;
    if (notify != null) return notify(title: title, body: body);
    const AndroidNotificationDetails androidPlatformChannelSpecifics = AndroidNotificationDetails(
      'your_channel_id',
      'your_channel_name',
      channelDescription: 'your_channel_description',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: false,
      playSound: true,
      enableVibration: true,
      visibility: NotificationVisibility.public,
    );

    const NotificationDetails platformChannelSpecifics = NotificationDetails(android: androidPlatformChannelSpecifics);

    await flutterLocalNotificationsPlugin.show(
      0,
      title,
      body,
      platformChannelSpecifics,
      payload: 'item x',
    );
  }


  Future<void> _loadCrops() async {
    final cropDataManager = context.read<CropDataManager>();
    await cropDataManager.loadCrops();
    _checkConditions();
  }

  @override
  Widget build(BuildContext context) {
    final cropDataManager = context.watch<CropDataManager>();

    return Scaffold(
      backgroundColor: const Color.fromRGBO(246, 245, 245, 1),
      appBar: AppBar(
        title: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              'assets/Logo-appbar.svg',
              height: 30,
            ),
            const SizedBox(width: 8),
          ],
        ),
        centerTitle: false,
        automaticallyImplyLeading: false,
        backgroundColor: const Color.fromRGBO(246, 245, 245, 1),
        scrolledUnderElevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 15),
        // The full width keeps the cards in the center of a wide phone.
        child: SizedBox(
          width: double.infinity,
          child: Column(
            children: [
              if (cropDataManager.damagedCount > 0) ...[
                _fitWidth(DamagedPlantNote(count: cropDataManager.damagedCount)),
                const SizedBox(height: 15),
              ],
              _fitWidth(cropSummary(cropDataManager)),
              const SizedBox(height: 15),
              _fitWidth(taskList(cropDataManager)),
              const SizedBox(height: 15),
              widget.weatherCard ?? const WeatherPage(),
              const SizedBox(height: 15),
              addCropButton(cropDataManager),
            ],
          ),
        ),
      ),
    );
  }

  /// Limits [child] to the width of the other cards, or of a smaller phone.
  Widget _fitWidth(Widget child) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 370),
          child: child,
        ),
      );

  Widget cropSummary(CropDataManager cropDataManager) {
    final cropList = cropDataManager.cropList;

    if (cropList.isEmpty) {
      return Center(
        child: Container(
          constraints: const BoxConstraints(minHeight: 180),
          padding: const EdgeInsets.all(10.0),
          decoration: BoxDecoration(
            color: const Color.fromRGBO(193, 242, 176, 1),
            borderRadius: BorderRadius.circular(20.0),
          ),
          child: const Center(
            child: Text(
              'No Crops Found.\nPlease Add a Crop First.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 180),
      decoration: BoxDecoration(
        color: const Color.fromRGBO(193, 242, 176, 1),
        borderRadius: BorderRadius.circular(20.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(15.0),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final crop in cropList) CropSummaryCard(crop: crop),
            ],
          ),
        ),
      ),
    );
  }


  Widget taskList(CropDataManager cropDataManager) {
    final cropList = cropDataManager.cropList;
    if (cropList.isEmpty) {
      return Center(
        child: Container(
          constraints: const BoxConstraints(minHeight: 220),
          padding: const EdgeInsets.all(15.0),
          decoration: BoxDecoration(
            color: const Color.fromRGBO(193, 242, 176, 1),
            borderRadius: BorderRadius.circular(20.0),
          ),
          child: const Center(
            child: Text(
              'No Tasks Available.\nAdd a Crop First.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: const Color.fromRGBO(193, 242, 176, 1),//const Color(0xFFC1F2B0),
        borderRadius: BorderRadius.circular(20.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      height: 220,
      padding: const EdgeInsets.all(15.0),
      child: RawScrollbar(controller: _taskScroll, child: SingleChildScrollView(
        controller: _taskScroll,
        scrollDirection: Axis.vertical,
        child: Column(
          children: cropList.map((crop) {
            return Column(
              children: [
                getTaskTemp(crop),
                const SizedBox(height: 10),
                getTaskHumid(crop),
                const SizedBox(height: 10),
                getTaskLight(crop),
                const SizedBox(height: 10),
                getTaskSoil(crop),
                const SizedBox(height: 10),

              ],
            );
          }).toList(),
        ),
      ),),
    );
  }

  /// The task card of a missing reading. It uses the words of the soil card.
  Widget _noReadingCard(CropData crop, String label) => CropTaskCard(
        crop: crop,
        statusLabel: label,
        status: SoilResult.noReading.label,
        statusIcon: SoilResult.noReading.icon,
        task: SoilResult.noReading.advice,
      );

  Widget getTaskTemp(CropData crop) {
    final temperature = FuzzyLogic.wholeReading(crop.temperature);
    if (temperature == null) return _noReadingCard(crop, 'Temperature');
    return CropTaskCard(
      crop: crop,
      status: FuzzyLogic.getTemperatureStatus(temperature),
      task: FuzzyLogic.getTemperatureRecommendation(temperature),
    );
  }

  Widget getTaskHumid(CropData crop) {
    final humidity = FuzzyLogic.wholeReading(crop.humidity);
    if (humidity == null) return _noReadingCard(crop, 'Humidity');
    return CropTaskCard(
      crop: crop,
      status: FuzzyLogic.getHumidityStatus(humidity),
      task: FuzzyLogic.getHumidityRecommendation(humidity),
    );
  }

  Widget getTaskLight(CropData crop) {
    final lightIntensity = FuzzyLogic.wholeReading(crop.lightIntensity);
    if (lightIntensity == null) return _noReadingCard(crop, 'Light');
    return CropTaskCard(
      crop: crop,
      status: FuzzyLogic.getLightStatus(lightIntensity),
      task: FuzzyLogic.getLightRecommendation(lightIntensity),
    );
  }

  Widget getTaskSoil(CropData crop) {
    final result = FuzzyLogic.soilResult(crop.soil, crop.soilNeed);
    return CropTaskCard(
      crop: crop,
      statusLabel: 'Soil',
      status: result.label,
      statusIcon: result.icon,
      task: result.advice,
    );
  }

  Widget addCropButton(CropDataManager cropDataManager) {
    return ElevatedButton(
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const AddCrop()),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color.fromRGBO(0, 105, 46, 1),
        minimumSize: const Size(180, 50),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.0),
        ),
      ),
      child: const Text(
        'Add Crop',
        style: TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontFamily: 'Inter',
          fontWeight: FontWeight.w700,
          fontStyle: FontStyle.normal,
        ),
      ),
    );
  }
}
