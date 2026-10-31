import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ferit_raspored/models/lecture.dart';
import 'package:ferit_raspored/providers/semester_groups_provider.dart';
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

  Future<void> _save(SemesterGroups found) async {
    // Only groups that have a chip here. Drops leftovers that can't be
    // unticked, e.g. from a previous study.
    await ref
        .read(myGroupsProvider.notifier)
        .save(_selected.where(found.groups.containsKey).toSet());
    // Opened from another screen -> go back. First launch -> main.dart
    // switches to the main screen by itself when the saved groups change.
    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final semester = ref.watch(semesterGroupsProvider);
    final studyName = ref.watch(studyProvider)?.name;
    // Only a finished scan of the current study. AsyncValue is a sealed
    // class: AsyncData, AsyncLoading or AsyncError. While the provider
    // reloads after a study change it's AsyncLoading, and its `.value`
    // still holds the *previous* study's groups, so `.value` isn't enough.
    final found = switch (semester) {
      AsyncData(:final value) when value.isDone => value,
      _ => null,
    };
    // Once, before the chips are built.
    if (found != null && !_autoSelected) {
      _autoSelectSingles(_groupsByType(found.groups));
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
            // All groups appear together, once every week is checked.
            child: switch (semester) {
              _ when found != null => _GroupSections(
                groupsByType: _groupsByType(found.groups),
                selected: _selected,
                onToggle: _toggle,
              ),
              AsyncError() => ErrorMessage(
                onRetry: () => ref.invalidate(semesterGroupsProvider),
              ),
              // Partial results only for the counter; ignore an old
              // study's value while reloading.
              _ => _SearchingGroups(
                foundCount: semester.isReloading
                    ? 0
                    : semester.value?.groups.length ?? 0,
              ),
            },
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
                // Disabled until the search ends. Then it works even with
                // no groups: you still see the classes for everyone.
                onPressed: found == null ? null : () => _save(found),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The semester's group labels, sorted, under their class type.
Map<LectureType, List<String>> _groupsByType(Map<String, LectureType> groups) {
  final result = <LectureType, List<String>>{};
  for (final MapEntry(key: group, value: type) in groups.entries) {
    result.putIfAbsent(type, () => []).add(group);
  }
  return result.map((type, groups) => MapEntry(type, groups..sort()));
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

/// Big spinner in the middle while the semester's weeks are downloading.
class _SearchingGroups extends StatelessWidget {
  const _SearchingGroups({required this.foundCount});

  final int foundCount;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox.square(
              dimension: 56,
              child: CircularProgressIndicator(strokeWidth: 5),
            ),
            const SizedBox(height: 24),
            const Text(
              'Tražim grupe…',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              foundCount == 0
                  ? 'Pregledavam sve tjedne semestra.'
                  : 'Pregledavam sve tjedne semestra. '
                        'Dosad pronađeno: $foundCount',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown when the semester's schedule has no group labels at all.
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
        'Ovaj semestar nema nastave s grupama, pa nema što označiti. '
        'Možeš nastaviti bez grupa i dodati ih kasnije u Postavkama.',
        style: TextStyle(fontSize: 15, color: AppColors.text),
      ),
    );
  }
}
