import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:ferit_raspored/models/attendance.dart';
import 'package:ferit_raspored/models/lecture.dart';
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
}
