import 'package:flutter_test/flutter_test.dart';

import 'package:ferit_raspored/data/dummy_lectures.dart';
import 'package:ferit_raspored/data/reminders.dart';

void main() {
  const myGroups = {'PI-PR', 'PI-AV1', 'PI-LV1'};

  test('only my future classes, soonest first, N minutes before', () {
    final reminders = planReminders(
      lectures: dummyLectures.reversed, // order shouldn't matter
      myGroups: myGroups,
      minutesBefore: 15,
      now: DateTime(2026, 10, 19, 9), // Monday 9:00
    );

    // Monday 8:15 has already started, so it's skipped.
    final first = reminders.first;
    expect(first.at, DateTime(2026, 10, 19, 10, 45)); // AV1 at 11:00
    expect(first.title, 'Za 15 min: Baze podataka');
    expect(first.body, 'Auditorne vježbe · K2-12 · 11:00–12:30');
    // Never another group's class (AV2 runs at the same time).
    expect(reminders.where((r) => r.at == first.at), hasLength(1));
    // Sorted, and numbered 0, 1, 2…
    for (var i = 1; i < reminders.length; i++) {
      expect(reminders[i].at.isAfter(reminders[i - 1].at), isTrue);
      expect(reminders[i].id, i);
    }
  });

  test('a reminder whose time has passed is skipped', () {
    // 10:50: AV1 starts at 11:00, so "15 min before" was at 10:45.
    final reminders = planReminders(
      lectures: dummyLectures,
      myGroups: myGroups,
      minutesBefore: 15,
      now: DateTime(2026, 10, 19, 10, 50),
    );
    expect(reminders.first.title, isNot('Za 15 min: Baze podataka'));
  });

  test('never more than iOS allows', () {
    final many = [
      for (var day = 0; day < 100; day++)
        for (final lecture in dummyLectures)
          if (lecture.group == 'PI-PR') lecture,
    ];
    final reminders = planReminders(
      lectures: many,
      myGroups: myGroups,
      minutesBefore: 5,
      now: DateTime(2026, 1, 1),
    );
    expect(reminders.length, lessThanOrEqualTo(maxReminders));
  });

  group('evening reminders', () {
    final week = [for (var i = 0; i < 7; i++) DateTime(2026, 10, 19 + i)];

    List<Reminder> plan({required DateTime now, int minutes = 15}) =>
        planReminders(
          lectures: dummyLectures,
          myGroups: myGroups,
          minutesBefore: minutes,
          now: now,
          days: week,
        );

    test('20:00 the day before: the first class, or none', () {
      final reminders = plan(now: DateTime(2026, 10, 18, 12)); // Sunday
      final sundayEvening = reminders.firstWhere(
        (r) => r.at == DateTime(2026, 10, 18, 20),
      );
      expect(sundayEvening.title, 'Sutra: Baze podataka u 08:15');
      expect(sundayEvening.body, 'Predavanja · P1 · 08:15–10:45');

      // Saturday (24.10.) has no classes of mine.
      final fridayEvening = reminders.firstWhere(
        (r) => r.at == DateTime(2026, 10, 23, 20),
      );
      expect(fridayEvening.title, 'Sutra nemaš nastave');
    });

    test('no evening reminder on Saturday (no classes on Sunday)', () {
      final reminders = plan(now: DateTime(2026, 10, 18, 12));
      expect(
        reminders.where((r) => r.at == DateTime(2026, 10, 24, 20)),
        isEmpty,
      );
    });

    test('evenings already past are skipped, all in time order', () {
      final reminders = plan(now: DateTime(2026, 10, 20, 21)); // Tue 21:00
      expect(
        reminders.where((r) => r.title.startsWith('Sutra')).first.at,
        DateTime(2026, 10, 21, 20), // Wednesday evening, for Thursday
      );
      for (var i = 1; i < reminders.length; i++) {
        expect(reminders[i].at.isAfter(reminders[i - 1].at), isTrue);
      }
    });

    test('an hour before reads "Za 1 h"', () {
      final reminders = plan(now: DateTime(2026, 10, 19, 6), minutes: 60);
      expect(reminders.first.title, 'Za 1 h: Baze podataka');
      expect(reminders.first.at, DateTime(2026, 10, 19, 7, 15));
      expect(minutesLabel(15), '15 min');
    });
  });
}
