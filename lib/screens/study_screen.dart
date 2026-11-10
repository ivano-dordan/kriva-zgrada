import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ferit_raspored/models/study_program.dart';
import 'package:ferit_raspored/providers/attendance_provider.dart';
import 'package:ferit_raspored/providers/schedule_provider.dart';
import 'package:ferit_raspored/providers/settings_provider.dart';
import 'package:ferit_raspored/theme/app_colors.dart';
import 'package:ferit_raspored/widgets/app_header.dart';
import 'package:ferit_raspored/widgets/big_button.dart';
import 'package:ferit_raspored/widgets/browse_dialog.dart';
import 'package:ferit_raspored/widgets/study_choice.dart';
import 'package:ferit_raspored/widgets/error_message.dart';

/// Korak 2/3 – program, year and smjer inside the [category] from Korak 1.
/// The header's back arrow returns to Korak 1.
///
/// With [browse], it's the last step of "Pregledaj raspored": it shows the
/// chosen study in Dan without saving anything (no Korak 3).
class StudyScreen extends ConsumerStatefulWidget {
  const StudyScreen({super.key, required this.category, this.browse = false});

  final StudyCategory category;
  final bool browse;

  @override
  ConsumerState<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends ConsumerState<StudyScreen> {
  StudyProgram? _program;
  int? _year;
  StudyOption? _option;

  // Accordion: one program card open at a time.
  StudyProgram? _openProgram;
  bool _initialized = false;

  /// First build with data: open the saved study if it's in this category
  /// (changing it from Postavke), otherwise the first program (as in the
  /// design).
  void _initFrom(List<StudyProgram> programs) {
    _initialized = true;
    // Browsing: the study being viewed (a browsed one, or mine).
    final savedCode = widget.browse
        ? ref.read(browseStudyProvider)?.code ?? ref.read(studyProvider)?.code
        : ref.read(studyProvider)?.code;
    for (final program in programs) {
      for (final option in program.options) {
        if (option.code == savedCode) {
          _program = _openProgram = program;
          _year = option.year;
          _option = option;
          return;
        }
      }
    }
    _openProgram = programs.firstOrNull;
  }

  void _pickYear(StudyProgram program, int year) {
    final options = program.optionsForYear(year);
    setState(() {
      _program = program;
      _year = year;
      // Only one option for that year (no smjer) -> it's chosen right away.
      _option = options.length == 1 ? options.first : null;
    });
  }

  void _pickOption(StudyOption option) {
    setState(() => _option = option);
  }

  void _toggleProgram(StudyProgram program) {
    setState(() => _openProgram = _openProgram == program ? null : program);
  }

  /// Browse mode: look at the chosen study in Dan; my study stays as it is.
  void _showBrowsed() {
    startBrowsing(ref, _program!, _option!);
    // Close Korak 1 and 2 together: back to Dan.
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _save() async {
    final program = _program!;
    final option = _option!;
    final previousCode = ref.read(studyProvider)?.code;
    await ref
        .read(studyProvider.notifier)
        .save(
          SavedStudy(
            code: option.code,
            name: program.displayName(option),
            subtitle: program.subtitle,
            fullName: program.fullName,
          ),
        );
    // A different study: its attendance marks no longer belong to me.
    // Only now, once the new study is really saved – going back in
    // Korak 1–2 keeps them.
    if (previousCode != null && previousCode != option.code) {
      await ref.read(attendanceProvider.notifier).clearAll();
    }
    // Close Korak 1 and Korak 2 together. First launch: underneath,
    // main.dart has already switched to Korak 3. From Postavke: back there.
    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final programs = ref.watch(studyProgramsProvider);
    // Pre-select before reading _program/_option below, so the button
    // already shows the saved study on the first build.
    if (programs.value case final all? when !_initialized) {
      _initFrom(_inCategory(all));
    }
    final program = _program;
    final option = _option;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Column(
        children: [
          AppHeader(
            title: widget.browse
                ? const StepTitle(title: 'Pregledaj raspored')
                : const StepTitle(title: 'Odaberi studij', step: 'Korak 2/3'),
          ),
          Expanded(
            child: programs.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => ErrorMessage(
                onRetry: () => ref.invalidate(studyProgramsProvider),
              ),
              data: (all) => _buildList(_inCategory(all)),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                screenSidePadding,
                8,
                screenSidePadding,
                16,
              ),
              child: BigButton(
                // Shows the choice: "Dalje: odaberi grupe · PI 3. godina".
                label: switch ((widget.browse, program, option)) {
                  (true, final p?, final o?) =>
                    'Prikaži raspored · ${p.displayName(o)}',
                  (true, _, _) => 'Prikaži raspored',
                  (false, final p?, final o?) =>
                    'Dalje: odaberi grupe · ${p.displayName(o)}',
                  (false, _, _) => 'Dalje: odaberi grupe',
                },
                onPressed: option == null
                    ? null
                    : widget.browse
                    ? _showBrowsed
                    : _save,
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<StudyProgram> _inCategory(List<StudyProgram> all) =>
      all.where((p) => p.category == widget.category).toList();

  Widget _buildList(List<StudyProgram> programs) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        screenSidePadding,
        24,
        screenSidePadding,
        16,
      ),
      children: [
        Text(
          widget.category.label,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 12),
        for (final program in programs)
          _ExpandableCard(
            title: program.name,
            isOpen: _openProgram == program,
            onToggle: () => _toggleProgram(program),
            child: _programChoices(program),
          ),
      ],
    );
  }

  /// Godina boxes, and Smjer boxes once a year with several options is picked.
  Widget _programChoices(StudyProgram program) {
    final isThis = program == _program;
    final year = isThis ? _year : null;
    final options = year == null
        ? <StudyOption>[]
        : program.optionsForYear(year);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
            selectedIndex: isThis && _option != null
                ? options.indexOf(_option!)
                : null,
            onTap: (index) => _pickOption(options[index]),
          ),
        ],
      ],
    );
  }
}

/// White card with a title and chevron; open = blue outline + [child].
class _ExpandableCard extends StatelessWidget {
  const _ExpandableCard({
    required this.title,
    required this.isOpen,
    required this.onToggle,
    required this.child,
  });

  final String title;
  final bool isOpen;
  final VoidCallback onToggle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: isOpen
              ? const BorderSide(color: AppColors.primary, width: 2)
              : const BorderSide(color: AppColors.borderLight),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                    Icon(
                      isOpen ? Icons.expand_less : Icons.expand_more,
                      color: isOpen ? AppColors.primary : AppColors.textMuted,
                    ),
                  ],
                ),
              ),
            ),
            // AnimatedSize: the card grows and shrinks smoothly.
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              alignment: Alignment.topCenter,
              child: isOpen
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                      child: child,
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }
}
