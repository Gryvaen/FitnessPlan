import 'package:flutter/material.dart';

import '../../l10n/app_localizations_ext.dart';
import '../theme/sport_chrome.dart';

/// Built-in cup / bottle shortcuts for water foods.
class WaterPortionChips extends StatelessWidget {
  const WaterPortionChips({
    super.key,
    required this.selectedMl,
    required this.onSelected,
  });

  final double selectedMl;
  final ValueChanged<double> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _chip(
          label: '${l10n.waterCupPortion} · ${kWaterCupPortionMl.round()} ml',
          ml: kWaterCupPortionMl,
        ),
        _chip(
          label:
              '${l10n.waterBottlePortion} · ${kWaterBottlePortionMl.round()} ml',
          ml: kWaterBottlePortionMl,
        ),
      ],
    );
  }

  Widget _chip({required String label, required double ml}) {
    final selected = (selectedMl - ml).abs() < 0.01;
    return SoftChip(
      label: label,
      selected: selected,
      onTap: () => onSelected(ml),
    );
  }
}
