import 'package:ferit_raspored/models/lecture.dart';
import 'package:ferit_raspored/utils/dates.dart';

/// How the student marked a class in Detalji.
enum AttendanceStatus {
  prisutan('Prisutan'),
  djelomicno('Djelomično'), // partly there: some of the hours
  odsutan('Odsutan'),
  nijeOdrzano('Nije održano'); // the class didn't happen

  const AttendanceStatus(this.label);

  final String label;

  /// "Nije održano" is left out of both numbers: it neither helps nor
  /// hurts the percentage.
  bool get countsInTotal => this != nijeOdrzano;
}

/// One marked class, saved on the phone.
///
/// A self-contained snapshot: it keeps everything the attendance screens
/// need (subject, time, room…), so they can be drawn from saved records
/// alone – also for past weeks or classes FERIT later removes.
class AttendanceRecord {
  const AttendanceRecord({
    required this.studyCode,
    required this.subject,
    required this.type,
    required this.group,
    required this.start,
    required this.end,
    required this.room,
    required this.status,
    required this.attendedHours,
    required this.totalHours,
    this.professor = '',
    this.occurrence = 0,
    this.totalOccurrences = 0,
    this.note,
  });

  /// A mark for [lecture] of study [studyCode].
  ///
  /// [attendedHours] only matters for [AttendanceStatus.djelomicno]. All
  /// hours turn it into prisutan and 0 into odsutan, so "partly" always
  /// means really partly.
  factory AttendanceRecord.forLecture({
    required String studyCode,
    required Lecture lecture,
    required AttendanceStatus status,
    int? attendedHours,
  }) {
    final total = lecture.teachingHours;
    var finalStatus = status;
    if (status == AttendanceStatus.djelomicno) {
      final attended = (attendedHours ?? 0).clamp(0, total);
      if (attended == total) finalStatus = AttendanceStatus.prisutan;
      if (attended == 0) finalStatus = AttendanceStatus.odsutan;
    }
    return AttendanceRecord(
      studyCode: studyCode,
      subject: lecture.subject,
      type: lecture.type,
      group: lecture.group,
      start: lecture.start,
      end: lecture.end,
      room: lecture.room,
      status: finalStatus,
      attendedHours: switch (finalStatus) {
        AttendanceStatus.prisutan => total,
        AttendanceStatus.djelomicno => attendedHours!.clamp(1, total - 1),
        AttendanceStatus.odsutan || AttendanceStatus.nijeOdrzano => 0,
      },
      totalHours: total,
      professor: lecture.professor,
      occurrence: lecture.occurrence,
      totalOccurrences: lecture.totalOccurrences,
      note: lecture.note,
    );
  }

  final String studyCode;
  final String subject;
  final LectureType type;
  final String? group;
  final DateTime start;
  final DateTime end;
  final String room;
  final AttendanceStatus status;
  final int attendedHours;
  final int totalHours;

  // Only so Detalji opened from the attendance screens looks the same as
  // from Dan ('' / 0 in marks saved before these were kept).
  final String professor;
  final int occurrence;
  final int totalOccurrences;
  final String? note;

  /// Which class this mark belongs to. Not [Lecture.id]: a new room,
  /// professor or note must not detach a mark from its class.
  String get key => keyFor(
    studyCode: studyCode,
    subject: subject,
    type: type,
    group: group,
    start: start,
  );

  /// The key of [lecture]'s mark, to look it up.
  static String keyOf(String studyCode, Lecture lecture) => keyFor(
    studyCode: studyCode,
    subject: lecture.subject,
    type: lecture.type,
    group: lecture.group,
    start: lecture.start,
  );

  static String keyFor({
    required String studyCode,
    required String subject,
    required LectureType type,
    required String? group,
    required DateTime start,
  }) => [
    studyCode,
    subject,
    type.name,
    group ?? '',
    start.toUtc().toIso8601String(),
  ].join('|');

  /// The class this mark is for, rebuilt from the snapshot – to open its
  /// Detalji from the attendance screens, even offline or after FERIT
  /// removed the class.
  Lecture toLecture() => Lecture(
    subject: subject,
    type: type,
    start: start,
    end: end,
    room: room,
    professor: professor,
    group: group,
    occurrence: occurrence,
    totalOccurrences: totalOccurrences,
    note: note,
  );

  Map<String, Object?> toJson() => {
    'studyCode': studyCode,
    'subject': subject,
    'type': type.name,
    'group': group,
    'start': start.toUtc().toIso8601String(),
    'end': end.toUtc().toIso8601String(),
    'room': room,
    'status': status.name,
    'attendedHours': attendedHours,
    'totalHours': totalHours,
    'professor': professor,
    'occurrence': occurrence,
    'totalOccurrences': totalOccurrences,
    'note': note,
  };

  factory AttendanceRecord.fromJson(Map<String, Object?> json) =>
      AttendanceRecord(
        studyCode: json['studyCode']! as String,
        subject: json['subject']! as String,
        type: LectureType.values.byName(json['type']! as String),
        group: json['group'] as String?,
        start: DateTime.parse(json['start']! as String).toLocal(),
        end: DateTime.parse(json['end']! as String).toLocal(),
        room: json['room']! as String,
        status: AttendanceStatus.values.byName(json['status']! as String),
        attendedHours: json['attendedHours']! as int,
        totalHours: json['totalHours']! as int,
        // Missing in marks saved before these fields existed.
        professor: json['professor'] as String? ?? '',
        occurrence: json['occurrence'] as int? ?? 0,
        totalOccurrences: json['totalOccurrences'] as int? ?? 0,
        note: json['note'] as String?,
      );
}

/// Below this percentage a subject gets the red "Ispod 70 %" warning.
/// A fixed placeholder for now – FERIT's real rules differ per subject.
const attendanceThreshold = 70;

/// "24/32 · 75 %" for some records, e.g. one subject's labs.
class AttendanceSummary {
  const AttendanceSummary({
    required this.attendedHours,
    required this.countedHours,
  });

  /// Adds up [records], leaving out "nije održano" from both numbers.
  factory AttendanceSummary.of(Iterable<AttendanceRecord> records) {
    var attended = 0;
    var counted = 0;
    for (final record in records) {
      if (!record.status.countsInTotal) continue;
      attended += record.attendedHours;
      counted += record.totalHours;
    }
    return AttendanceSummary(attendedHours: attended, countedHours: counted);
  }

  final int attendedHours;
  final int countedHours;

  /// 0–100, rounded; null when nothing counts yet (no "0 %" for nothing).
  int? get percent =>
      countedHours == 0 ? null : (attendedHours * 100 / countedHours).round();

  bool get isBelowThreshold =>
      percent != null && percent! < attendanceThreshold;
}

/// The marks of one subject + type, e.g. Arhitektura računala · LV.
///
/// Grouped by subject and type, not by group: after switching from PI-LV2
/// to PI-LV1, the old and new labs add up together.
class SubjectAttendance {
  SubjectAttendance({
    required this.subject,
    required this.type,
    required this.records,
  }) : summary = AttendanceSummary.of(records);

  final String subject;
  final LectureType type;
  final List<AttendanceRecord> records; // oldest first
  final AttendanceSummary summary;

  /// [records] grouped by subject + type, each group's records by time.
  static List<SubjectAttendance> groupAll(Iterable<AttendanceRecord> records) {
    final groups = <(String, LectureType), List<AttendanceRecord>>{};
    for (final record in records) {
      groups.putIfAbsent((record.subject, record.type), () => []).add(record);
    }
    return [
      for (final MapEntry(key: (subject, type), value: list) in groups.entries)
        SubjectAttendance(
          subject: subject,
          type: type,
          records: list..sort((a, b) => a.start.compareTo(b.start)),
        ),
    ];
  }
}

/// What the small circle on a day card in Moji termini shows.
enum CardMark {
  prisutan('Prisutan'),
  djelomicno('Djelomično'),
  odsutan('Odsutan'),
  nijeOdrzano('Nije održano'),
  unmarked('Nije označeno'); // "?": over, but not marked yet

  const CardMark(this.label);

  final String label; // for screen readers
}

/// The mark on [lecture]'s card, or null for no mark.
///
/// - Marked: its status.
/// - Not marked, already over at [now], and on or after the day its group
///   was added ([groupAddedDates]): "?" – so the student notices it.
/// - Otherwise (later today, still running, or from before they picked
///   the group): nothing.
CardMark? cardMarkFor({
  required Lecture lecture,
  required AttendanceRecord? record,
  required Map<String, DateTime> groupAddedDates,
  required DateTime now,
}) {
  if (record != null) {
    return switch (record.status) {
      AttendanceStatus.prisutan => CardMark.prisutan,
      AttendanceStatus.djelomicno => CardMark.djelomicno,
      AttendanceStatus.odsutan => CardMark.odsutan,
      AttendanceStatus.nijeOdrzano => CardMark.nijeOdrzano,
    };
  }
  if (!lecture.end.isBefore(now)) return null;
  final since = trackedSince(lecture, groupAddedDates);
  if (since == null || dateOnly(lecture.start).isBefore(since)) return null;
  return CardMark.unmarked;
}

/// From which day [lecture] should be marked: the day its group was
/// added. A class for everyone (no group, TZK) has no group of its own, so
/// it counts from the earliest of my groups. null: not one of my groups.
DateTime? trackedSince(Lecture lecture, Map<String, DateTime> groupAddedDates) {
  final group = lecture.group;
  if (group != null) return groupAddedDates[group];
  if (groupAddedDates.isEmpty) return null;
  return groupAddedDates.values.reduce((a, b) => a.isBefore(b) ? a : b);
}
