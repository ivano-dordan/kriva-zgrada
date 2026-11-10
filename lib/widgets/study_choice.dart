import 'package:flutter/material.dart';

import 'package:ferit_raspored/models/study_program.dart';
import 'package:ferit_raspored/theme/app_colors.dart';

// Godina / Smjer boxes, shared by Korak 2 and "Pregledaj drugi studij".

const _selectedText = Color(0xFF1A45B8);

/// Smjer box text: "(stari)" reads as "Stari plan", as in the design.
String trackLabel(StudyOption option) => switch (option.track) {
  '' => 'Osnovni', // only next to e.g. "(ispiti)" in the same year
  '(stari)' => 'Stari plan',
  final track => track,
};

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
      ),
    );
  }
}

/// Equal-width boxes, up to three per row (Godina 1. / 2. / 3., Smjer IKT / ET).
class ChoiceGrid extends StatelessWidget {
  const ChoiceGrid({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onTap,
  });

  static const _maxPerRow = 3;
  static const _gap = 10.0;

  final List<String> labels;
  final int? selectedIndex;
  final void Function(int index) onTap;

  @override
  Widget build(BuildContext context) {
    // Two options -> two wide boxes; three or more -> three per row.
    final perRow = labels.length < _maxPerRow ? labels.length : _maxPerRow;
    final rows = (labels.length / perRow).ceil();

    return Column(
      children: [
        for (var row = 0; row < rows; row++)
          Padding(
            padding: EdgeInsets.only(top: row == 0 ? 0 : _gap),
            child: Row(
              children: [
                for (var col = 0; col < perRow; col++) ...[
                  if (col > 0) const SizedBox(width: _gap),
                  Expanded(
                    // Empty space keeps the last row's boxes the same width.
                    child: row * perRow + col < labels.length
                        ? _ChoiceBox(
                            label: labels[row * perRow + col],
                            isSelected: selectedIndex == row * perRow + col,
                            onTap: () => onTap(row * perRow + col),
                          )
                        : const SizedBox(),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _ChoiceBox extends StatelessWidget {
  const _ChoiceBox({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? AppColors.primarySoft : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isSelected
            ? const BorderSide(color: AppColors.primary, width: 1.5)
            : const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          height: 44,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              // Long smjer names (e.g. "DRB (stari)") shrink instead of
              // overflowing the box.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? _selectedText : AppColors.text,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
