import 'package:ferit_raspored/models/lecture.dart';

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
      );
}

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
}
