import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ferit_raspored/models/lecture.dart';
import 'package:ferit_raspored/models/week_schedule.dart';
import 'package:ferit_raspored/providers/schedule_provider.dart';
import 'package:ferit_raspored/providers/semester_groups_provider.dart';
import 'package:ferit_raspored/providers/settings_provider.dart';

Lecture _lecture(String group, LectureType type) => Lecture(
  subject: 'Predmet',
  type: type,
  start: DateTime(2026, 10, 19, 8),
  end: DateTime(2026, 10, 19, 10),
  room: 'K2-12',
  professor: '',
  group: group,
  occurrence: 1,
  totalOccurrences: 15,
);

WeekSchedule _teaching(int n, List<Lecture> lectures) =>
    WeekSchedule(lectures: lectures, weekLabel: '$n. nastavni tj. ');

/// A tiny semester around "today" (Monday 19.10.2026).
final _weeks = {
  DateTime(2026, 10, 5): const WeekSchedule(
    lectures: [],
    weekLabel: '5. ispitni tj. ',
  ),
  DateTime(2026, 10, 12): _teaching(1, [_lecture('PI-PR', LectureType.pr)]),
  DateTime(2026, 10, 19): _teaching(2, [_lecture('PI-LV1', LectureType.lv)]),
  // Holidays: no classes, but the semester goes on after them.
  DateTime(2026, 10, 26): const WeekSchedule(
    lectures: [],
    weekLabel: '2026.g. 44.tj ',
  ),
  DateTime(2026, 11, 2): _teaching(3, [_lecture('PI-KV1', LectureType.kv)]),
  DateTime(2026, 11, 9): const WeekSchedule(
    lectures: [],
    weekLabel: '1. ispitni tj. ',
  ),
};

void main() {
  test('walks the semester until the exam weeks on both sides', () async {
    SharedPreferences.setMockInitialValues({'studyCode': '3-59'});
    final prefs = await SharedPreferences.getInstance();
    final requested = <DateTime>[];
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        todayProvider.overrideWithValue(DateTime(2026, 10, 19)),
        scheduleProvider.overrideWith((ref, monday) {
          requested.add(monday);
          return _weeks[monday] ??
              (throw StateError('Should not download $monday'));
        }),
      ],
    );
    addTearDown(container.dispose);

    // A Completer is a Future we finish ourselves: here, once the
    // provider says it has walked through every week.
    final done = Completer<SemesterGroups>();
    container.listen(semesterGroupsProvider, (previous, next) {
      if (next.value case final groups? when groups.isDone) {
        done.complete(groups);
      }
    });
    final found = await done.future;

    expect(found.groups, {
      'PI-PR': LectureType.pr,
      'PI-LV1': LectureType.lv,
      'PI-KV1': LectureType.kv,
    });
    // This week, back to the exam week, then forward to the next one.
    expect(requested, [
      DateTime(2026, 10, 19),
      DateTime(2026, 10, 12),
      DateTime(2026, 10, 5),
      DateTime(2026, 10, 26),
      DateTime(2026, 11, 2),
      DateTime(2026, 11, 9),
    ]);
  });
}
