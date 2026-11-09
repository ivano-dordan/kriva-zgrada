import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ferit_raspored/data/attendance_store.dart';
import 'package:ferit_raspored/models/attendance.dart';
import 'package:ferit_raspored/models/lecture.dart';
import 'package:ferit_raspored/providers/settings_provider.dart';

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
