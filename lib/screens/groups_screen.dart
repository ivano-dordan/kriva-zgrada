import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ferit_raspored/models/lecture.dart';
import 'package:ferit_raspored/providers/schedule_provider.dart';
import 'package:ferit_raspored/providers/settings_provider.dart';
import 'package:ferit_raspored/theme/lecture_type_colors.dart';
import 'package:ferit_raspored/widgets/error_message.dart';

/// Korak 2/2 – the student ticks the groups they're in.
class GroupsScreen extends ConsumerStatefulWidget {
  const GroupsScreen({super.key});

  @override
  ConsumerState<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends ConsumerState<GroupsScreen> {
  // Starts with the saved groups, so editing keeps groups that don't
  // appear in this week's schedule (e.g. KV groups).
  late final Set<String> _selected = {...?ref.read(myGroupsProvider)};

  void _toggle(String group) {
    setState(() {
      if (!_selected.remove(group)) {
        _selected.add(group);
      }
    });
  }

  Future<void> _save() async {
    await ref.read(myGroupsProvider.notifier).save(_selected);
    // Opened from Moji termini -> go back. First launch -> main.dart
    // switches to Moji termini by itself when the saved groups change.
    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final schedule = ref.watch(selectedWeekScheduleProvider);
    final studyName = ref.watch(studyProvider)?.name ?? 'Odaberi grupe';

    return Scaffold(
      appBar: AppBar(title: Text('$studyName · Korak 2/2')),
      body: schedule.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) =>
            ErrorMessage(onRetry: () => ref.invalidate(scheduleProvider)),
        data: (week) => _GroupSections(
          groupsByType: _groupsByType(week.lectures),
          selected: _selected,
          onToggle: _toggle,
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: _selected.isEmpty ? null : _save,
            child: const Text('Prikaži raspored'),
          ),
        ),
      ),
    );
  }
}

/// Every group label in the schedule, sorted, under its class type.
Map<LectureType, List<String>> _groupsByType(List<Lecture> lectures) {
  final result = <LectureType, Set<String>>{};
  for (final lecture in lectures) {
    final group = lecture.group;
    if (group != null) {
      result.putIfAbsent(lecture.type, () => {}).add(group);
    }
  }
  return result.map((type, groups) => MapEntry(type, groups.toList()..sort()));
}

class _GroupSections extends StatelessWidget {
  const _GroupSections({
    required this.groupsByType,
    required this.selected,
    required this.onToggle,
  });

  final Map<LectureType, List<String>> groupsByType;
  final Set<String> selected;
  final void Function(String group) onToggle;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Označi grupe u kojima si. Samo će se ti termini prikazivati '
          'u "Moji termini".',
        ),
        // LectureType.values keeps the design's order: PR, AV, LV, KV.
        for (final type in LectureType.values)
          if (groupsByType[type] case final groups?) ...[
            const SizedBox(height: 24),
            Text(type.label, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final group in groups)
                  FilterChip(
                    label: Text(group),
                    selected: selected.contains(group),
                    onSelected: (_) => onToggle(group),
                    selectedColor: type.background,
                    side: BorderSide(color: type.labelColor),
                    labelStyle: TextStyle(color: type.labelColor),
                    checkmarkColor: type.labelColor,
                  ),
              ],
            ),
          ],
      ],
    );
  }
}
