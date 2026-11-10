import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ferit_raspored/data/attendance_store.dart';
import 'package:ferit_raspored/models/attendance.dart';
import 'package:ferit_raspored/models/lecture.dart';
import 'package:ferit_raspored/models/week_schedule.dart';
import 'package:ferit_raspored/providers/schedule_provider.dart';
import 'package:ferit_raspored/providers/settings_provider.dart';
import 'package:ferit_raspored/utils/dates.dart';

/// Opened in main() (it reads a file), then overridden there – like
/// sharedPreferencesProvider.
final attendanceStoreProvider = Provider<AttendanceStore>(
  (ref) => throw UnimplementedError('Overridden in main()'),
);

/// Every attendance mark, by [AttendanceRecord.key].
class AttendanceNotifier extends Notifier<Map<String, AttendanceRecord>> {
  @override
  Map<String, AttendanceRecord> build() => {
    for (final record in ref.watch(attendanceStoreProvider).initialRecords)
      record.key: record,
  };

  /// The mark of [lecture] in my study, or null if it isn't marked.
  AttendanceRecord? markOf(Lecture lecture) {
    final study = ref.read(studyProvider);
    if (study == null) return null;
    return state[AttendanceRecord.keyOf(study.code, lecture)];
  }

  /// Marks [lecture] (of my study). [attendedHours] is for "partly there".
  Future<void> mark(
    Lecture lecture,
    AttendanceStatus status, {
    int? attendedHours,
  }) async {
    final study = ref.read(studyProvider);
    if (study == null) return;
    final record = AttendanceRecord.forLecture(
      studyCode: study.code,
      lecture: lecture,
      status: status,
      attendedHours: attendedHours,
    );
    // A new map: Riverpod only notices a change when state is a new object.
    state = {...state, record.key: record};
    await ref.read(attendanceStoreProvider).save(state.values);
  }

  /// Deletes every mark – after I change to a different study.
  Future<void> clearAll() async {
    state = {};
    await ref.read(attendanceStoreProvider).save([]);
  }

  /// Removes [lecture]'s mark (tapping the selected button again).
  Future<void> unmark(Lecture lecture) async {
    final study = ref.read(studyProvider);
    if (study == null) return;
    state = {...state}..remove(AttendanceRecord.keyOf(study.code, lecture));
    await ref.read(attendanceStoreProvider).save(state.values);
  }
}

final attendanceProvider =
    NotifierProvider<AttendanceNotifier, Map<String, AttendanceRecord>>(
      AttendanceNotifier.new,
    );

/// My study's marks in the current semester, by subject + type. Derived
/// state: recomputed whenever the marks, the study or the day change.
final semesterAttendanceProvider = Provider<List<SubjectAttendance>>((ref) {
  final study = ref.watch(studyProvider);
  if (study == null) return [];
  final since = semesterStart(ref.watch(todayProvider));
  return SubjectAttendance.groupAll([
    for (final record in ref.watch(attendanceProvider).values)
      if (record.studyCode == study.code && !record.start.isBefore(since))
        record,
  ]);
});

/// My past classes of [subject] + type that are over but not marked (the
/// "Nije označeno" rows), oldest first.
///
/// Reads the weeks since my earliest group was added – usually saved on the
/// phone already (scheduleProvider is cache-first), one week at a time.
final unmarkedClassesProvider =
    FutureProvider.family<List<Lecture>, (String, LectureType)>((
      ref,
      key,
    ) async {
      final (subject, type) = key;
      final study = ref.watch(studyProvider);
      final myGroups = ref.watch(myGroupsProvider) ?? {};
      final addedDates = ref.watch(groupAddedDatesProvider);
      final marks = ref.watch(attendanceProvider);
      final now = ref.watch(clockProvider)();
      if (study == null || addedDates.isEmpty) return [];

      final firstDay = addedDates.values.reduce(
        (a, b) => a.isBefore(b) ? a : b,
      );
      final thisMonday = mondayOf(now);
      final unmarked = <Lecture>[];
      for (
        var monday = mondayOf(firstDay);
        !monday.isAfter(thisMonday);
        monday = addDays(monday, 7)
      ) {
        final WeekSchedule week;
        try {
          week = await ref.read(scheduleProvider(monday).future);
        } catch (_) {
          continue; // e.g. offline and never saved: skip that week
        }
        if (!ref.mounted) return [];
        for (final lecture in week.lectures) {
          if (lecture.subject != subject || lecture.type != type) continue;
          if (!lecture.isForGroups(myGroups)) continue;
          final mark = cardMarkFor(
            lecture: lecture,
            record: marks[AttendanceRecord.keyOf(study.code, lecture)],
            groupAddedDates: addedDates,
            now: now,
          );
          if (mark == CardMark.unmarked) unmarked.add(lecture);
        }
      }
      return unmarked;
    }, retry: (retryCount, error) => null);
