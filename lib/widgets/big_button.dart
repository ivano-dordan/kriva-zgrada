import 'package:flutter/material.dart';

import 'package:ferit_raspored/theme/app_colors.dart';

/// Full-width blue 56 px button: "Dalje: odaberi grupe", "Prikaži
/// raspored", "Prikaži tjedan …". [onPressed] null = disabled.
class BigButton extends StatelessWidget {
  const BigButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.35),
          disabledForegroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        onPressed: onPressed,
        // Long labels ("Dalje: odaberi grupe · Računarstvo 1. godina")
        // shrink to one line instead of wrapping.
        child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
      ),
    );
  }
}
