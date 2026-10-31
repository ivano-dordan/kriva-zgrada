import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    state = groups;
  }

  Future<void> clear() async {
    await ref.read(sharedPreferencesProvider).remove(_key);
    state = null;
  }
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
