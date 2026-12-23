import 'package:flutter/material.dart';
import '../CropData.dart';

/// The picture of each crop. Empty code: the build step adds the icon.
class LeafIcon extends StatelessWidget {
  const LeafIcon({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// The Home card with the name and the soil result of one crop.
/// Empty code: the build step adds the card.
class CropSummaryCard extends StatelessWidget {
  final CropData crop;

  const CropSummaryCard({super.key, required this.crop});

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// One Home task card: temperature, humidity, light, or soil.
/// Empty code: the build step adds the card.
class CropTaskCard extends StatelessWidget {
  final CropData crop;
  final String status;
  final String task;
  final IconData? statusIcon;

  const CropTaskCard({
    super.key,
    required this.crop,
    required this.status,
    required this.task,
    this.statusIcon,
  });

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
