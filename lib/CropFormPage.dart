// ignore_for_file: file_names
import 'package:flutter/material.dart';
import 'CropData.dart';

/// The Add and Edit screens. Empty code: the build step adds the form.
class CropFormPage extends StatefulWidget {
  /// The key of the "Date planted" field.
  static const dateFieldKey = Key('date-planted');

  final String deviceId;
  final CropData? crop;
  final DateTime Function() now;

  const CropFormPage.add({
    super.key,
    required this.deviceId,
    this.now = DateTime.now,
  }) : crop = null;

  CropFormPage.edit({
    super.key,
    required CropData this.crop,
    this.now = DateTime.now,
  }) : deviceId = crop.devID;

  @override
  State<CropFormPage> createState() => _CropFormPageState();
}

class _CropFormPageState extends State<CropFormPage> {
  @override
  Widget build(BuildContext context) => const Scaffold();
}
