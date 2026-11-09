import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ferit_raspored/providers/time_provider.dart';
import 'package:ferit_raspored/utils/dates.dart';

/// Loaded once in main() before the app starts, then overridden there.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Overridden in main()'),
);

/// The study picked in Korak 1.
class SavedStudy {
  const SavedStudy({
    required this.code,
    required this.name,
    this.subtitle,
    this.fullName,
  });

  final String code; // '3-59'
  final String name; // 'PI 3. godina'
  final String? subtitle; // 'Sveuč. prijediplomski · Računarstvo'
  final String? fullName; // 'Sveučilišni prijediplomski studij Računarstvo'
}

/// The study picked in Korak 1, or null if not picked yet.
class StudyNotifier extends Notifier<SavedStudy?> {
  static const _codeKey = 'studyCode';
  static const _nameKey = 'studyName';
  static const _subtitleKey = 'studySubtitle';
  static const _fullNameKey = 'studyFullName';

  @override
  SavedStudy? build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final code = prefs.getString(_codeKey);
    final name = prefs.getString(_nameKey);
    if (code == null || name == null) {
      return null;
    }
    return SavedStudy(
      code: code,
      name: name,
      // Missing for studies saved before these fields existed.
      subtitle: prefs.getString(_subtitleKey),
      fullName: prefs.getString(_fullNameKey),
    );
  }

  Future<void> save(SavedStudy study) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_codeKey, study.code);
    await prefs.setString(_nameKey, study.name);
    if (study.subtitle case final subtitle?) {
      await prefs.setString(_subtitleKey, subtitle);
    }
    if (study.fullName case final fullName?) {
      await prefs.setString(_fullNameKey, fullName);
    }
    // Groups belong to one study, so a different study needs new groups.
    if (study.code != state?.code) {
      await ref.read(myGroupsProvider.notifier).clear();
    }
    state = study;
  }
}

final studyProvider = NotifierProvider<StudyNotifier, SavedStudy?>(
  StudyNotifier.new,
);

/// The groups the student picked in Korak 2, or null if not picked yet.
class MyGroupsNotifier extends Notifier<Set<String>?> {
  static const _key = 'myGroups';

  @override
  Set<String>? build() {
    final saved = ref.watch(sharedPreferencesProvider).getStringList(_key);
    return saved?.toSet();
  }

  Future<void> save(Set<String> groups) async {
    await ref
        .read(sharedPreferencesProvider)
        .setStringList(_key, groups.toList());
    await ref.read(groupAddedDatesProvider.notifier).keepOnly(groups);
    state = groups;
  }

  Future<void> clear() async {
    await ref.read(sharedPreferencesProvider).remove(_key);
    await ref.read(groupAddedDatesProvider.notifier).keepOnly({});
    state = null;
  }
}

/// The day each of my groups was added. A past unmarked class gets a "?"
/// only from that day on, so attendance tracking starts when the student
/// picks a group – and switching groups creates no false "?" marks.
///
/// Saved as ["PI-LV1=2026-11-09", …] next to the groups.
class GroupAddedDatesNotifier extends Notifier<Map<String, DateTime>> {
  static const key = 'groupAddedDates';

  @override
  Map<String, DateTime> build() =>
      _read(ref.watch(sharedPreferencesProvider).getStringList(key));

  /// Groups in [groups] that are new get today; ones that stay keep their
  /// date; removed ones lose it (re-adding a group starts it again).
  Future<void> keepOnly(Set<String> groups) async {
    final today = ref.read(todayProvider);
    state = {for (final group in groups) group: state[group] ?? today};
    await ref.read(sharedPreferencesProvider).setStringList(key, _write(state));
  }

  static Map<String, DateTime> _read(List<String>? saved) => {
    for (final entry in saved ?? <String>[])
      // A broken date is just left out (?value skips nulls).
      if (entry.split('=') case [final group, final date])
        group: ?DateTime.tryParse(date),
  };

  static List<String> _write(Map<String, DateTime> dates) => [
    for (final MapEntry(key: group, value: day) in dates.entries)
      '$group=${day.year}-${day.month.toString().padLeft(2, '0')}-'
          '${day.day.toString().padLeft(2, '0')}',
  ];
}

final groupAddedDatesProvider =
    NotifierProvider<GroupAddedDatesNotifier, Map<String, DateTime>>(
      GroupAddedDatesNotifier.new,
    );

/// Groups saved by an app version without added dates count as added
/// [today] – the day this version first runs. Called once in main().
Future<void> addMissingGroupDates(
  SharedPreferences prefs,
  DateTime today,
) async {
  final groups = prefs.getStringList('myGroups') ?? [];
  final dates = GroupAddedDatesNotifier._read(
    prefs.getStringList(GroupAddedDatesNotifier.key),
  );
  if (groups.every(dates.containsKey)) return;
  await prefs.setStringList(
    GroupAddedDatesNotifier.key,
    GroupAddedDatesNotifier._write({
      for (final group in groups) group: dates[group] ?? dateOnly(today),
    }),
  );
}

final myGroupsProvider = NotifierProvider<MyGroupsNotifier, Set<String>?>(
  MyGroupsNotifier.new,
);

/// [Lecture.id]s of new/changed classes the student has already tapped, so
/// their blue dot stays gone (also after a restart).
class SeenLecturesNotifier extends Notifier<Set<String>> {
  static const _key = 'seenLectures';

  // Ids of classes older than this are dropped, so the list stays small.
  static const _keepFor = Duration(days: 120);

  @override
  Set<String> build() {
    final saved = ref.watch(sharedPreferencesProvider).getStringList(_key);
    return {...?saved};
  }

  Future<void> markSeen(String lectureId) async {
    if (state.contains(lectureId)) return;
    final cutoff = DateTime.now().subtract(_keepFor);
    final seen = {
      lectureId,
      for (final id in state)
        if (_startOf(id)?.isAfter(cutoff) ?? false) id,
    };
    state = seen;
    await ref.read(sharedPreferencesProvider).setStringList(_key, [...seen]);
  }

  /// The class's start time, which is the third part of its id.
  static DateTime? _startOf(String lectureId) {
    final parts = lectureId.split('|');
    return parts.length > 2 ? DateTime.tryParse(parts[2]) : null;
  }
}

final seenLecturesProvider =
    NotifierProvider<SeenLecturesNotifier, Set<String>>(
      SeenLecturesNotifier.new,
    );
