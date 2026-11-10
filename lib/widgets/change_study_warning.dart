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
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.text,
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: const Text('Odustani'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: FilledButton.styleFrom(
                        backgroundColor: _danger,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      // Shrinks rather than wraps with a large font.
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('Promijeni studij'),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
