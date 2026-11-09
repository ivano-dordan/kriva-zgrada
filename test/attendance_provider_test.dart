import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ferit_raspored/data/attendance_store.dart';
import 'package:ferit_raspored/data/dummy_lectures.dart';
import 'package:ferit_raspored/models/attendance.dart';
import 'package:ferit_raspored/models/lecture.dart';
import 'package:ferit_raspored/models/week_schedule.dart';
import 'package:ferit_raspored/providers/attendance_provider.dart';
import 'package:ferit_raspored/providers/schedule_provider.dart';
import 'package:ferit_raspored/providers/settings_provider.dart';

Lecture _lecture(String subject, String group) =>
    dummyLectures.firstWhere((l) => l.subject == subject && l.group == group);

AttendanceRecord _mark(
  Lecture lecture,
  AttendanceStatus status, {
  String studyCode = '3-59',
}) => AttendanceRecord.forLecture(
  studyCode: studyCode,
  lecture: lecture,
  status: status,
);

/// My study 3-59 with my usual groups, added on Monday 19.10.2026; it's
/// Friday 23.10. at 23:00. The fake schedule has classes only that week.
Future<ProviderContainer> _container(List<AttendanceRecord> marks) async {
  SharedPreferences.setMockInitialValues({
    'studyCode': '3-59',
    'studyName': 'PI 3. godina',
    'myGroups': ['PI-PR', 'PI-PR1', 'PI-AV', 'PI-AV1', 'PI-LV1'],
    'groupAddedDates': [
      for (final g in ['PI-PR', 'PI-PR1', 'PI-AV', 'PI-AV1', 'PI-LV1'])
        '$g=2026-10-19',
    ],
  });
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      attendanceStoreProvider.overrideWithValue(MemoryAttendanceStore(marks)),
      todayProvider.overrideWithValue(DateTime(2026, 10, 23)),
      clockProvider.overrideWithValue(() => DateTime(2026, 10, 23, 23)),
      scheduleProvider.overrideWith(
        (ref, monday) => monday == DateTime(2026, 10, 19)
            ? WeekSchedule(lectures: dummyLectures)
            : const WeekSchedule(lectures: []),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('the overview counts only my study and this semester', () async {
    final baze = _lecture('Baze podataka', 'PI-PR');
    final lastSpring = Lecture(
      subject: baze.subject,
      type: baze.type,
      start: DateTime(2026, 4, 20, 8, 15),
      end: DateTime(2026, 4, 20, 10, 45),
      room: baze.room,
      professor: '',
      group: baze.group,
      occurrence: 0,
      totalOccurrences: 0,
    );
    final container = await _container([
      _mark(baze, AttendanceStatus.prisutan),
      _mark(lastSpring, AttendanceStatus.odsutan), // another semester
      _mark(baze, AttendanceStatus.odsutan, studyCode: '1-65'), // other study
    ]);

    final [entry] = container.read(semesterAttendanceProvider);
    expect(entry.subject, 'Baze podataka');
    expect(entry.summary.attendedHours, 3);
    expect(entry.summary.countedHours, 3);
  });

  test('"Nije označeno": my past classes without a mark', () async {
    final container = await _container([
      _mark(_lecture('Baze podataka', 'PI-AV1'), AttendanceStatus.odsutan),
    ]);
    Future<List<Lecture>> unmarked(String subject, LectureType type) =>
        container.read(unmarkedClassesProvider((subject, type)).future);

    // AV1 is marked; AV2 isn't my group.
    expect(await unmarked('Baze podataka', LectureType.av), isEmpty);
    // Only my lab (LV1), not LV2.
    final [lab] = await unmarked('Programsko inženjerstvo', LectureType.lv);
    expect(lab.group, 'PI-LV1');
    expect(await unmarked('Operacijski sustavi', LectureType.pr), hasLength(1));
  });
}
