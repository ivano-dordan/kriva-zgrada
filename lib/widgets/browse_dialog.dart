import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ferit_raspored/models/study_program.dart';
import 'package:ferit_raspored/providers/home_tab_provider.dart';
import 'package:ferit_raspored/providers/schedule_provider.dart';
import 'package:ferit_raspored/providers/settings_provider.dart';
import 'package:ferit_raspored/screens/study_category_screen.dart';
import 'package:ferit_raspored/theme/app_colors.dart';
import 'package:ferit_raspored/widgets/error_message.dart';
import 'package:ferit_raspored/widgets/study_choice.dart';

/// "Pregledaj drugi studij": another year or smjer of the program I'm
/// looking at, then its schedule in Dan – without changing my study.
Future<void> showBrowseDialog(BuildContext context) {
  return showDialog(
    context: context,
    barrierColor: const Color(0x8C0F1B33), // dark scrim, like Detalji
    builder: (context) => const _BrowseDialog(),
  );
}

/// Shows [option] of [program] in Dan without changing my study – or just
/// my normal schedule if it IS my study. Used by the dialog and by Korak 2
/// in browse mode.
void startBrowsing(WidgetRef ref, StudyProgram program, StudyOption option) {
  final browse = ref.read(browseStudyProvider.notifier);
  if (option.code == ref.read(studyProvider)?.code) {
    browse.stop();
  } else {
    browse.browse(
      SavedStudy(
        code: option.code,
        name: program.displayName(option),
        subtitle: program.subtitle,
        fullName: program.fullName,
      ),
    );
  }
  // The browse view is Dan (also when started from Kalendar).
  ref.read(homeTabProvider.notifier).select(HomeTab.day);
}

class _BrowseDialog extends ConsumerStatefulWidget {
  const _BrowseDialog();

  @override
  ConsumerState<_BrowseDialog> createState() => _BrowseDialogState();
}

class _BrowseDialogState extends ConsumerState<_BrowseDialog> {
  StudyProgram? _program;
  int? _year;
  StudyOption? _option;
  bool _initialized = false;

  /// Once the programs are in: pre-select the study I'm looking at (the
  /// browsed one while browsing, otherwise mine).
  void _initFrom(List<StudyProgram> programs) {
    _initialized = true;
    final code =
        ref.read(browseStudyProvider)?.code ?? ref.read(studyProvider)?.code;
    for (final program in programs) {
      for (final option in program.options) {
        if (option.code == code) {
          _program = program;
          _year = option.year;
          _option = option;
          return;
        }
      }
    }
  }

  void _pickYear(StudyProgram program, int year) {
    final options = program.optionsForYear(year);
    setState(() {
      _year = year;
      // Only one option that year (no smjer): chosen right away.
      _option = options.length == 1 ? options.first : null;
    });
  }

  void _show() {
    startBrowsing(ref, _program!, _option!);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final programs = ref.watch(studyProgramsProvider);
    if (programs.value case final all? when !_initialized) _initFrom(all);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Pregledaj drugi studij',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                ),
                Material(
                  color: AppColors.bg,
                  borderRadius: BorderRadius.circular(12),
                  child: Tooltip(
                    message: 'Zatvori',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Navigator.of(context).pop(),
                      child: const SizedBox.square(
                        dimension: 44,
                        child: Icon(Icons.close, color: AppColors.navy),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: programs.when(
                loading: () => const SizedBox(
                  height: 140,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, stackTrace) => ErrorMessage(
                  onRetry: () => ref.invalidate(studyProgramsProvider),
                ),
                data: (_) => _choices(),
              ),
            ),
            const SizedBox(height: 16),
            const Divider(height: 1, color: AppColors.borderLight),
            // The full Korak 1 → 2 in browse mode, for another program or
            // category.
            InkWell(
              onTap: () {
                // Taken before pop: this dialog's context is gone after it.
                final navigator = Navigator.of(context);
                navigator.pop();
                navigator.push(
                  MaterialPageRoute(
                    builder: (context) =>
                        const StudyCategoryScreen(browse: true),
                  ),
                );
              },
              child: const Padding(
                padding: EdgeInsets.fromLTRB(0, 14, 4, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Drugi studij ili vrsta studija',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    Icon(Icons.chevron_right, color: AppColors.primary),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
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
                        onPressed: _option == null ? null : _show,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        child: const Text('Prikaži'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Category and program, then Godina and (if needed) Smjer boxes.
  Widget _choices() {
    final program = _program;
    if (program == null) {
      return const Padding(
        padding: EdgeInsets.only(top: 16),
        child: Text(
          'Trenutni studij nije pronađen na FERIT-ovom popisu.',
          style: TextStyle(fontSize: 15, color: AppColors.textMuted),
        ),
      );
    }
    final year = _year;
    final options = year == null
        ? <StudyOption>[]
        : program.optionsForYear(year);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        Text(
          program.category.label,
          style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
        ),
        Text(
          program.name,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
          ),
        ),
        const FieldLabel('Godina'),
        ChoiceGrid(
          labels: [for (final y in program.years) '$y.'],
          selectedIndex: year == null ? null : program.years.indexOf(year),
          onTap: (index) => _pickYear(program, program.years[index]),
        ),
        if (options.length > 1) ...[
          const FieldLabel('Smjer'),
          ChoiceGrid(
            labels: [for (final option in options) trackLabel(option)],
            selectedIndex: _option == null ? null : options.indexOf(_option!),
            onTap: (index) => setState(() => _option = options[index]),
          ),
        ],
      ],
    );
  }
}
