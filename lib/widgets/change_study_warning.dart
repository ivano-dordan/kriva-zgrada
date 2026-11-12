import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ferit_raspored/providers/attendance_provider.dart';
import 'package:ferit_raspored/screens/study_category_screen.dart';
import 'package:ferit_raspored/theme/app_colors.dart';

const _danger = Color(0xFFB3261E);
const _dangerSoft = Color(0xFFFDECEA);

/// Starts changing MY study: opens Korak 1 – after a warning if there are
/// attendance marks, because a different study deletes them all.
///
/// The marks are deleted only once Korak 2 really saves another study, so
/// "Odustani" here or going back in Korak 1–2 keeps everything.
Future<void> openStudyChange(BuildContext context, WidgetRef ref) async {
  if (ref.read(attendanceProvider).isNotEmpty) {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: const Color(0x8C0F1B33), // dark scrim, like Detalji
      builder: (context) => const _ChangeStudyWarning(),
    );
    // null: closed by tapping outside – the same as "Odustani".
    if (confirmed != true || !context.mounted) return;
  }
  await Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (context) => const StudyCategoryScreen()));
}

const _buttonPadding = 12.0; // left and right inside each button

/// 16 px bold – or smaller, so the widest of [labels] fits [maxWidth].
/// Measured with a TextPainter (lays text out without drawing it), using the
/// app's button font and the phone's text size setting.
TextStyle _fittingLabelStyle(
  BuildContext context,
  List<String> labels,
  double maxWidth,
) {
  final base = Theme.of(context).textTheme.labelLarge!
      .copyWith(fontSize: 16, fontWeight: FontWeight.w700);
  var widest = 0.0;
  for (final label in labels) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: base),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    widest = max(widest, painter.width);
    painter.dispose();
  }
  if (widest <= maxWidth) return base;
  return base.copyWith(fontSize: (16 * maxWidth / widest).floorToDouble());
}

/// "Promijeniti studij?" – returns true for "Promijeni studij".
class _ChangeStudyWarning extends StatelessWidget {
  const _ChangeStudyWarning();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: _dangerSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.warning_amber_rounded,
                size: 34,
                color: _danger,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Promijeniti studij?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Promjenom studija izgubit ćeš sve podatke o prisutnosti. '
              'Ovu radnju nije moguće poništiti.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                height: 1.4,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 22),
            // Both labels in one font size that fits the narrower button,
            // so they always match (smaller on a narrow phone).
            LayoutBuilder(
              builder: (context, constraints) {
                const gap = 10.0;
                final style = _fittingLabelStyle(context, const [
                  'Odustani',
                  'Promijeni studij',
                ], (constraints.maxWidth - gap) / 2 - 2 * _buttonPadding);
                final shape = RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                );
                const padding = EdgeInsets.symmetric(
                  horizontal: _buttonPadding,
                );
                return Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(false),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.text,
                            side: const BorderSide(color: AppColors.border),
                            shape: shape,
                            padding: padding,
                            textStyle: style,
                          ),
                          child: const Text('Odustani', maxLines: 1),
                        ),
                      ),
                    ),
                    const SizedBox(width: gap),
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: FilledButton(
                          onPressed: () => Navigator.of(context).pop(true),
                          style: FilledButton.styleFrom(
                            backgroundColor: _danger,
                            shape: shape,
                            padding: padding,
                            textStyle: style,
                          ),
                          child: const Text('Promijeni studij', maxLines: 1),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
