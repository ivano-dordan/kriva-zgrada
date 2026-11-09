import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:ferit_raspored/models/attendance.dart';
import 'package:ferit_raspored/models/lecture.dart';
import 'package:ferit_raspored/utils/dates.dart';
import 'package:ferit_raspored/utils/teaching_hours.dart';

/// A lab on Monday 19.10.2026 from 11:30, [minutes] long (180 = 4 hours).
Lecture _lab({int minutes = 180, String room = 'K3-13', String? group}) =>
    Lecture(
      subject: 'Arhitektura računala',
      type: LectureType.lv,
      start: DateTime(2026, 10, 19, 11, 30),
      end: DateTime(2026, 10, 19, 11, 30).add(Duration(minutes: minutes)),
      room: room,
      professor: 'VULIĆ LUKRECIA',
      group: group ?? 'PI-LV1',
      occurrence: 4,
      totalOccurrences: 15,
    );

AttendanceRecord _mark(
  AttendanceStatus status, {
  int? attended,
  int minutes = 180,
}) => AttendanceRecord.forLecture(
  studyCode: '3-59',
  lecture: _lab(minutes: minutes),
  status: status,
  attendedHours: attended,
);

void main() {
  group('teaching hours', () {
    test('45-minute hours, rounded down, at least 1', () {
      final start = DateTime(2026, 10, 19, 8);
      int hours(int minutes) =>
          teachingHoursBetween(start, start.add(Duration(minutes: minutes)));

      expect(hours(90), 2); // 08:00–09:30
      expect(hours(180), 4); // 11:30–14:30
      expect(hours(195), 4); // 09:45–13:00
      expect(hours(45), 1);
      expect(hours(30), 1); // never 0
      expect(_lab().teachingHours, 4);
    });

    test('Croatian plural forms', () {
      expect(teachingHoursLabel(1), '1 nastavni sat');
      expect(teachingHoursLabel(2), '2 nastavna sata');
      expect(teachingHoursLabel(4), '4 nastavna sata');
      expect(teachingHoursLabel(5), '5 nastavnih sati');
      expect(teachingHoursLabel(11), '11 nastavnih sati');
      expect(teachingHoursLabel(12), '12 nastavnih sati');
      expect(teachingHoursLabel(21), '21 nastavni sat');
      expect(teachingHoursLabel(22), '22 nastavna sata');
    });
  });

  group('AttendanceRecord', () {
    test('hours follow the status', () {
      expect(_mark(AttendanceStatus.prisutan).attendedHours, 4);
      expect(_mark(AttendanceStatus.odsutan).attendedHours, 0);
      expect(_mark(AttendanceStatus.nijeOdrzano).attendedHours, 0);
      expect(_mark(AttendanceStatus.prisutan).totalHours, 4);

      final partly = _mark(AttendanceStatus.djelomicno, attended: 2);
      expect(partly.status, AttendanceStatus.djelomicno);
      expect(partly.attendedHours, 2);
    });

    test('"partly" with all or no hours becomes prisutan / odsutan', () {
      final all = _mark(AttendanceStatus.djelomicno, attended: 4);
      expect(all.status, AttendanceStatus.prisutan);
      expect(all.attendedHours, 4);

      final none = _mark(AttendanceStatus.djelomicno, attended: 0);
      expect(none.status, AttendanceStatus.odsutan);
      expect(none.attendedHours, 0);
    });

    test('the key ignores the room, but not the group', () {
      String key(Lecture lecture) => AttendanceRecord.keyOf('3-59', lecture);

      expect(key(_lab(room: 'K2-12')), key(_lab()));
      expect(key(_lab(group: 'PI-LV2')), isNot(key(_lab())));
      expect(_mark(AttendanceStatus.prisutan).key, key(_lab()));
    });

    test('survives being saved as JSON and read back', () {
      final record = _mark(AttendanceStatus.djelomicno, attended: 3);
      final back = AttendanceRecord.fromJson(
        jsonDecode(jsonEncode(record.toJson())) as Map<String, Object?>,
      );

      expect(back.key, record.key);
      expect(back.status, AttendanceStatus.djelomicno);
      expect(back.attendedHours, 3);
      expect(back.totalHours, 4);
      expect(back.room, 'K3-13');
      expect(back.start, record.start);
      expect(back.end, record.end);
      // Kept so Detalji from the attendance screens is complete.
      expect(back.professor, 'VULIĆ LUKRECIA');
      expect(back.occurrence, 4);
      expect(back.totalOccurrences, 15);
    });

    test('rebuilds the full class for Detalji', () {
      final lecture = _mark(AttendanceStatus.prisutan).toLecture();
      expect(lecture.professor, 'VULIĆ LUKRECIA');
      expect(lecture.occurrence, 4);
      expect(lecture.totalOccurrences, 15);
      expect(lecture.group, 'PI-LV1');
      expect(
        AttendanceRecord.keyOf('3-59', lecture),
        _mark(AttendanceStatus.prisutan).key,
      );
    });

    test('marks saved before professor/count were kept still load', () {
      final old = _mark(AttendanceStatus.prisutan).toJson()
        ..remove('professor')
        ..remove('occurrence')
        ..remove('totalOccurrences')
        ..remove('note');
      final back = AttendanceRecord.fromJson(old);
      expect(back.professor, '');
      expect(back.totalOccurrences, 0);
    });
  });

  group('AttendanceSummary', () {
    test('"nije održano" counts in neither number', () {
      final summary = AttendanceSummary.of([
        _mark(AttendanceStatus.prisutan), // 4/4
        _mark(AttendanceStatus.djelomicno, attended: 2), // 2/4
        _mark(AttendanceStatus.odsutan, minutes: 90), // 0/2
        _mark(AttendanceStatus.nijeOdrzano), // left out
      ]);

      expect(summary.attendedHours, 6);
      expect(summary.countedHours, 10);
      expect(summary.percent, 60);
    });

    test('no percentage when nothing counts yet', () {
      expect(AttendanceSummary.of([]).percent, isNull);
      expect(
        AttendanceSummary.of([_mark(AttendanceStatus.nijeOdrzano)]).percent,
        isNull,
      );
    });
  });

  group('card marks', () {
    // The lab ends at 14:30 on Monday 19.10.2026.
    final added = {
      'PI-LV1': DateTime(2026, 10, 1),
      'PI-PR': DateTime(2026, 11, 2),
    };
    final afterLab = DateTime(2026, 10, 19, 15);

    CardMark? markFor(
      Lecture lecture, {
      AttendanceRecord? record,
      DateTime? now,
      Map<String, DateTime>? dates,
    }) => cardMarkFor(
      lecture: lecture,
      record: record,
      groupAddedDates: dates ?? added,
      now: now ?? afterLab,
    );

    test('a marked class shows its mark, even while it runs', () {
      final partly = _mark(AttendanceStatus.djelomicno, attended: 2);
      expect(markFor(_lab(), record: partly), CardMark.djelomicno);
      expect(
        markFor(
          _lab(),
          record: _mark(AttendanceStatus.odsutan),
          now: DateTime(2026, 10, 19, 12),
        ),
        CardMark.odsutan,
      );
    });

    test('"?" only once the class is over', () {
      expect(markFor(_lab()), CardMark.unmarked);
      expect(markFor(_lab(), now: DateTime(2026, 10, 19, 12)), isNull);
      expect(markFor(_lab(), now: DateTime(2026, 10, 19, 9)), isNull);
    });

    test('no "?" before the group was added', () {
      // Added on 25.10., the class was on 19.10.
      expect(
        markFor(_lab(), dates: {'PI-LV1': DateTime(2026, 10, 25)}),
        isNull,
      );
      // Added the same day: counts.
      expect(
        markFor(_lab(), dates: {'PI-LV1': DateTime(2026, 10, 19)}),
        CardMark.unmarked,
      );
    });

    test('a class for everyone counts from my earliest group', () {
      final makeup = Lecture(
        subject: 'Nadoknada',
        type: LectureType.unknown,
        start: DateTime(2026, 10, 19, 8),
        end: DateTime(2026, 10, 19, 9, 30),
        room: 'P1',
        professor: '',
        occurrence: 0,
        totalOccurrences: 0,
      );
      expect(trackedSince(makeup, added), DateTime(2026, 10, 1));
      expect(markFor(makeup), CardMark.unmarked);
      expect(markFor(makeup, dates: {}), isNull); // no groups: nothing
    });
  });

  group('semester and grouping', () {
    test('semester start and name', () {
      expect(semesterStart(DateTime(2026, 11, 9)), DateTime(2026, 10, 1));
      expect(semesterStart(DateTime(2027, 1, 20)), DateTime(2026, 10, 1));
      expect(semesterStart(DateTime(2027, 3, 15)), DateTime(2027, 3, 1));
      expect(semesterStart(DateTime(2027, 9, 30)), DateTime(2027, 3, 1));
      expect(semesterName(DateTime(2027, 2, 10)), 'Zimski semestar');
      expect(semesterName(DateTime(2027, 4, 10)), 'Ljetni semestar');
    });

    test('labs of an old and a new group add up together', () {
      final lv1 = _mark(AttendanceStatus.prisutan); // PI-LV1, 4 h
      final lv2 = AttendanceRecord.forLecture(
        studyCode: '3-59',
        lecture: _lab(group: 'PI-LV2'),
        status: AttendanceStatus.odsutan,
      );
      final [lab] = SubjectAttendance.groupAll([lv2, lv1]);

      expect(lab.subject, 'Arhitektura računala');
      expect(lab.records, hasLength(2));
      expect(lab.summary.attendedHours, 4);
      expect(lab.summary.countedHours, 8);
    });

    test("below 70 % gets the warning, 70 % itself doesn't", () {
      AttendanceSummary summary(int attended) =>
          AttendanceSummary(attendedHours: attended, countedHours: 100);
      expect(summary(69).isBelowThreshold, isTrue);
      expect(summary(70).isBelowThreshold, isFalse);
      expect(AttendanceSummary.of([]).isBelowThreshold, isFalse);
    });
  });
}
