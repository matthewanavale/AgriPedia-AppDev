import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'CropFormPage.dart';
import 'CropManager.dart';
import 'SensorSource.dart';
import 'package:provider/provider.dart'; // Import Provider

const _background = Color.fromRGBO(246, 245, 245, 1);

/// A message about a failed scan.
typedef _Message = ({String title, String text});

const _notACode = (
  title: 'That is not a sensor code',
  text: 'Use the square code on the side of your AgriPedia sensor.',
);
const _noData = (
  title: 'This sensor has no readings yet',
  text: 'Turn the sensor on and check its Wi-Fi. Then try again.',
);
const _readFailed = (
  title: 'We could not check the sensor',
  text: 'Check your internet connection. Then try again.',
);

class AddCrop extends StatefulWidget {
  final SensorSource? source;
  final Widget Function(
    BuildContext context,
    void Function(String? code) onCode,
  )? scannerBuilder;

  const AddCrop({Key? key, this.source, this.scannerBuilder}) : super(key: key);

  @override
  State<AddCrop> createState() => AddCropState();
}

class AddCropState extends State<AddCrop> {
  final _logger = Logger();
  late final SensorSource _source = widget.source ?? FirebaseSensorSource();
  bool _isChecking = false;
  _Message? _message;

  Future<void> _onCode(String? code) async {
    // The camera can send the same code again before it closes.
    if (_isChecking || _message != null) return;

    if (code == null || !isSensorCode(code)) {
      setState(() => _message = _notACode);
      return;
    }
    final crops = context.read<CropDataManager>().cropList;
    for (final crop in crops) {
      if (crop.devID != code) continue;
      final name = crop.name.isNotEmpty ? crop.name : crop.devID;
      setState(() => _message = (
            title: 'You already have this sensor',
            text: 'It is saved as "$name". '
                'To change it, go to the Analysis page.',
          ));
      return;
    }

    setState(() => _isChecking = true);
    _Message? failure;
    try {
      final hasData =
          await _source.hasData(code).timeout(const Duration(seconds: 10));
      if (!hasData) failure = _noData;
    } catch (e) {
      _logger.e('Error checking the sensor: $e');
      failure = _readFailed;
    }

    // The user can go back during the check.
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    if (failure != null) {
      setState(() {
        _isChecking = false;
        _message = failure;
      });
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => CropFormPage.add(deviceId: code)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final message = _message;
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        title: const Text('Scan QR Code'),
        backgroundColor: _background,
        scrolledUnderElevation: 0,
      ),
      body: message != null
          ? _messageView(message)
          : _isChecking
              ? _checkingView()
              : _scanner(context),
    );
  }

  Widget _scanner(BuildContext context) =>
      widget.scannerBuilder?.call(context, _onCode) ??
      MobileScanner(
        controller: MobileScannerController(
          detectionSpeed: DetectionSpeed.noDuplicates,
        ),
        onDetect: (capture) {
          if (capture.barcodes.isEmpty) return;
          _onCode(capture.barcodes.first.rawValue);
        },
      );

  Widget _checkingView() => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(
              color: Color.fromRGBO(0, 105, 46, 1),
            ),
            const SizedBox(height: 20),
            Semantics(
              liveRegion: true,
              child: const Text(
                'Checking the sensor',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 16,
                  color: Color.fromRGBO(38, 50, 56, 1),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _messageView(_Message message) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const ExcludeSemantics(
                child: Icon(
                  Icons.error_outline,
                  size: 48,
                  color: Color.fromRGBO(176, 0, 32, 1),
                ),
              ),
              const SizedBox(height: 16),
              Semantics(
                container: true,
                liveRegion: true,
                child: Column(
                  children: [
                    Text(
                      message.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: Color.fromRGBO(38, 50, 56, 1),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      message.text,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 16,
                        color: Color.fromRGBO(38, 50, 56, 1),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => setState(() => _message = null),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color.fromRGBO(0, 105, 46, 1),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(180, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20.0),
                  ),
                ),
                child: const Text(
                  'Try again',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}
