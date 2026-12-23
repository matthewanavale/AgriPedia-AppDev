import 'package:flutter/material.dart';
import '../CropData.dart';
import '../FuzzyLogic.dart';

const _textColor = Color.fromRGBO(38, 50, 56, 1);

BoxDecoration _cardDecoration() => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20.0),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.2),
          spreadRadius: 1,
          blurRadius: 3,
          offset: const Offset(0, 3),
        ),
      ],
    );

/// The picture of each crop.
class LeafIcon extends StatelessWidget {
  const LeafIcon({super.key});

  @override
  Widget build(BuildContext context) => const CircleAvatar(
        radius: 25,
        backgroundColor: Color.fromRGBO(193, 242, 176, 1),
        child: Icon(Icons.eco, size: 30, color: Color.fromRGBO(0, 105, 46, 1)),
      );
}

/// The name of a crop on one line. A crop with no name shows its sensor ID.
class _CropName extends StatelessWidget {
  final CropData crop;
  final FontWeight weight;

  const _CropName(this.crop, this.weight);

  @override
  Widget build(BuildContext context) => Text(
        crop.name.isNotEmpty ? crop.name : crop.devID,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: _textColor,
          fontSize: 15,
          fontWeight: weight,
          fontFamily: 'Inter',
        ),
      );
}

/// A small text with an optional icon in front of it.
class _StatusText extends StatelessWidget {
  final String text;
  final IconData? icon;

  const _StatusText(this.text, {this.icon});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: _textColor),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              text,
              style: const TextStyle(
                color: _textColor,
                fontSize: 10,
                fontWeight: FontWeight.normal,
                fontFamily: 'Inter',
              ),
            ),
          ),
        ],
      );
}

/// The Home card with the name and the soil result of one crop.
class CropSummaryCard extends StatelessWidget {
  final CropData crop;

  const CropSummaryCard({super.key, required this.crop});

  @override
  Widget build(BuildContext context) {
    final result = FuzzyLogic.soilResult(crop.soil, crop.soilNeed);
    return Container(
      decoration: _cardDecoration(),
      width: 130,
      constraints: const BoxConstraints(minHeight: 150),
      padding: const EdgeInsets.all(8.0),
      margin: const EdgeInsets.only(right: 8.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const LeafIcon(),
          const SizedBox(height: 8),
          _CropName(crop, FontWeight.normal),
          const SizedBox(height: 4),
          _StatusText(result.label, icon: result.icon),
        ],
      ),
    );
  }
}

/// One Home task card: temperature, humidity, light, or soil.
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
  Widget build(BuildContext context) => Container(
        decoration: _cardDecoration(),
        constraints: const BoxConstraints(minHeight: 81),
        padding: const EdgeInsets.all(10.0),
        child: Row(
          children: [
            const LeafIcon(),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CropName(crop, FontWeight.w600),
                  const SizedBox(height: 3),
                  _StatusText('Status: $status', icon: statusIcon),
                  _StatusText('Task: $task'),
                ],
              ),
            ),
          ],
        ),
      );
}
