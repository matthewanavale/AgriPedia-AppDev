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

/// A small text with an optional icon in front of it, or after it.
class _StatusText extends StatelessWidget {
  final String text;
  final IconData? icon;
  final bool iconLast;

  const _StatusText(this.text, {this.icon, this.iconLast = false});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null && !iconLast) ...[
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
          if (icon != null && iconLast) ...[
            const SizedBox(width: 4),
            Icon(icon, size: 14, color: _textColor),
          ],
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
    // One unit, so that a screen reader reads the name with its soil result.
    return Semantics(
      container: true,
      child: Container(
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
            _StatusText('Soil: ${result.label}', icon: result.icon),
          ],
        ),
      ),
    );
  }
}

/// One Home task card: temperature, humidity, light, or soil.
class CropTaskCard extends StatelessWidget {
  final CropData crop;
  final String statusLabel;
  final String status;
  final String task;
  final IconData? statusIcon;

  const CropTaskCard({
    super.key,
    required this.crop,
    this.statusLabel = 'Status',
    required this.status,
    required this.task,
    this.statusIcon,
  });

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        child: Container(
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
                    _StatusText(
                      '$statusLabel: $status',
                      icon: statusIcon,
                      iconLast: true,
                    ),
                    _StatusText('Task: $task'),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

/// The Home note about the stored plants that could not be loaded.
class DamagedPlantNote extends StatelessWidget {
  final int count;

  const DamagedPlantNote({super.key, required this.count});

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        // A screen reader announces the note when it appears.
        liveRegion: true,
        child: Container(
          decoration: _cardDecoration(),
          padding: const EdgeInsets.all(15.0),
          child: Row(
            children: [
              const Icon(Icons.warning_amber, size: 24, color: _textColor),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  count == 1
                      ? '1 saved plant could not be loaded. It is still saved '
                          'on this phone. You can add it again with Add Crop.'
                      : '$count saved plants could not be loaded. They are '
                          'still saved on this phone. You can add them again '
                          'with Add Crop.',
                  style: const TextStyle(
                    color: _textColor,
                    fontSize: 14,
                    fontFamily: 'Inter',
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}
