import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ferit_raspored/models/lecture.dart';
import 'package:ferit_raspored/providers/schedule_provider.dart';
import 'package:ferit_raspored/providers/settings_provider.dart';
import 'package:ferit_raspored/theme/app_colors.dart';
import 'package:ferit_raspored/theme/lecture_type_colors.dart';
import 'package:ferit_raspored/widgets/app_header.dart';
import 'package:ferit_raspored/widgets/big_button.dart';
import 'package:ferit_raspored/widgets/error_message.dart';

/// Korak 3/3 – the student ticks the groups they're in.
class GroupsScreen extends ConsumerStatefulWidget {
  const GroupsScreen({super.key});

  @override
  ConsumerState<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends ConsumerState<GroupsScreen> {
  // Starts with the saved groups, so editing keeps groups that don't
  // appear in this week's schedule (e.g. KV groups).
  late final Set<String> _selected = {...?ref.read(myGroupsProvider)};

  // Nothing saved yet (first launch or a new study), so it's safe to
  // pre-select. When editing via "Uredi", the saved choice is kept as is.
  late final bool _isFreshChoice = ref.read(myGroupsProvider) == null;
  bool _autoSelected = false;

  /// A type with only one group (e.g. just PI-PR) -> that group is yours.
  void _autoSelectSingles(Map<LectureType, List<String>> groupsByType) {
    _autoSelected = true;
    if (!_isFreshChoice) return;
    for (final groups in groupsByType.values) {
      if (groups.length == 1) _selected.add(groups.single);
    }
  }

  void _toggle(String group) {
    setState(() {
      if (!_selected.remove(group)) {
        _selected.add(group);
      }
    });
  }

  Future<void> _save() async {
    await ref.read(myGroupsProvider.notifier).save(_selected);
    // Opened from another screen -> go back. First launch -> main.dart
    // switches to the main screen by itself when the saved groups change.
    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final schedule = ref.watch(selectedWeekScheduleProvider);
    final studyName = ref.watch(studyProvider)?.name;
    // Once, when the groups first arrive (before the chips are built).
    if (schedule.value case final week? when !_autoSelected) {
      _autoSelectSingles(_groupsByType(week.lectures));
    }

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Column(
        children: [
          AppHeader(
            title: StepTitle(
              title: 'Odaberi grupe',
              subtitle: studyName,
              step: 'Korak 3/3',
            ),
          ),
          Expanded(
            child: schedule.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) =>
                  ErrorMessage(onRetry: () => ref.invalidate(scheduleProvider)),
              data: (week) => _GroupSections(
                groupsByType: _groupsByType(week.lectures),
                selected: _selected,
                onToggle: _toggle,
              ),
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
                label: 'Prikaži raspored',
                // Always enabled: with no groups you still see the classes
                // that are for everyone, and can add groups later.
                onPressed: _save,
              ),
            ),
          ),
        ],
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
      padding: const EdgeInsets.fromLTRB(
        screenSidePadding,
        20,
        screenSidePadding,
        16,
      ),
      children: [
        const Text(
          'Označi grupe u kojima si. Samo će se ti termini prikazivati '
          'u "Moji termini".',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 12),
        if (groupsByType.isEmpty) const _NoGroupsNote(),
        // LectureType.values keeps the design's order: PR, AV, LV, KV.
        for (final type in LectureType.values)
          if (groupsByType[type] case final groups?)
            _TypeCard(
              type: type,
              groups: groups,
              selected: selected,
              onToggle: onToggle,
            ),
      ],
    );
  }
}

/// Card in the type's background color with its groups as chips.
class _TypeCard extends StatelessWidget {
  const _TypeCard({
    required this.type,
    required this.groups,
    required this.selected,
    required this.onToggle,
  });

  final LectureType type;
  final List<String> groups;
  final Set<String> selected;
  final void Function(String group) onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: type.background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            type.label,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: type.labelColor,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final group in groups)
                _GroupChip(
                  group: group,
                  color: type.labelColor,
                  isSelected: selected.contains(group),
                  onTap: () => onToggle(group),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Selected: filled with the type color, white text and ✓.
/// Not selected: white with a type-colored outline.
class _GroupChip extends StatelessWidget {
  const _GroupChip({
    required this.group,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  final String group;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = isSelected ? Colors.white : color;

    return Material(
      color: isSelected ? color : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isSelected) ...[
                Icon(Icons.check, size: 18, color: foreground),
                const SizedBox(width: 8),
              ],
              Text(
                group,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown when this week's schedule has no group labels at all.
class _NoGroupsNote extends StatelessWidget {
  const _NoGroupsNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Text(
        'Ovaj tjedan nema nastave s grupama, pa nema što označiti. '
        'Možeš nastaviti bez grupa i dodati ih kasnije u Postavkama.',
        style: TextStyle(fontSize: 15, color: AppColors.text),
      ),
    );
  }
}
