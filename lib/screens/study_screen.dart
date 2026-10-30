import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ferit_raspored/models/study_program.dart';
import 'package:ferit_raspored/providers/schedule_provider.dart';
import 'package:ferit_raspored/providers/settings_provider.dart';
import 'package:ferit_raspored/widgets/error_message.dart';

/// Korak 1/2 – the student picks study program, year and smjer.
class StudyScreen extends ConsumerStatefulWidget {
  const StudyScreen({super.key});

  @override
  ConsumerState<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends ConsumerState<StudyScreen> {
  StudyProgram? _program;
  int? _year;
  StudyOption? _option;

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

  Future<void> _save() async {
    final program = _program!;
    final option = _option!;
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
    // Opened from Moji termini -> go back. First launch -> main.dart
    // switches to Korak 2 by itself when the saved study changes.
    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final programs = ref.watch(studyProgramsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Odaberi studij · Korak 1/2')),
      body: programs.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) =>
            ErrorMessage(onRetry: () => ref.invalidate(studyProgramsProvider)),
        data: (programs) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final category in StudyCategory.values) ...[
              Text(
                category.label,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              for (final program in programs)
                if (program.category == category)
                  _ProgramCard(
                    program: program,
                    initiallyExpanded: category == StudyCategory.undergraduate,
                    selectedYear: program == _program ? _year : null,
                    selectedOption: program == _program ? _option : null,
                    onYear: (year) => _pickYear(program, year),
                    onOption: _pickOption,
                  ),
              const SizedBox(height: 24),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: _option == null ? null : _save,
            child: const Text('Dalje: odaberi grupe'),
          ),
        ),
      ),
    );
  }
}

class _ProgramCard extends StatelessWidget {
  const _ProgramCard({
    required this.program,
    required this.initiallyExpanded,
    required this.selectedYear,
    required this.selectedOption,
    required this.onYear,
    required this.onOption,
  });

  final StudyProgram program;
  final bool initiallyExpanded;
  final int? selectedYear;
  final StudyOption? selectedOption;
  final void Function(int year) onYear;
  final void Function(StudyOption option) onOption;

  @override
  Widget build(BuildContext context) {
    final year = selectedYear;
    final options = year == null
        ? <StudyOption>[]
        : program.optionsForYear(year);

    return Card(
      child: ExpansionTile(
        title: Text(program.name),
        initiallyExpanded: initiallyExpanded,
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          const Text('Godina'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final y in program.years)
                ChoiceChip(
                  label: Text('$y.'),
                  selected: y == selectedYear,
                  onSelected: (_) => onYear(y),
                ),
            ],
          ),
          if (options.length > 1) ...[
            const SizedBox(height: 16),
            const Text('Smjer'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final option in options)
                  ChoiceChip(
                    // Only empty next to e.g. "(ispiti)" for the same year.
                    label: Text(
                      option.track.isEmpty ? 'Osnovni' : option.track,
                    ),
                    selected: option == selectedOption,
                    onSelected: (_) => onOption(option),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
