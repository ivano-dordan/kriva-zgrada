import 'package:ferit_raspored/utils/teaching_hours.dart';

enum LectureType {
  pr('PR', 'Predavanja'),
  av('AV', 'Auditorne vježbe'),
  lv('LV', 'Laboratorijske vježbe'),
  kv('KV', 'Konstrukcijske vježbe'),
  unknown('?', 'Nepoznato');

  const LectureType(this.code, this.label);

  final String code;
  final String label;

  /// Type from a group label: "PI-LV1" -> lv, "IKT-PR" -> pr.
  static LectureType fromGroupLabel(String group) {
    final match = RegExp(r'-(PR|AV|LV|KV)\d*$').firstMatch(group);
    return LectureType.values.firstWhere(
      (type) => type.code == match?.group(1),
      orElse: () => LectureType.unknown,
    );
  }
}

class Lecture {
  const Lecture({
    required this.subject,
    required this.type,
    required this.start,
    required this.end,
    required this.room,
    required this.professor,
    this.group,
    required this.occurrence,
    required this.totalOccurrences,
    this.isForWholeYear = false,
    this.note,
  });

  final String subject;
  final LectureType type;
  final DateTime start;
  final DateTime end;
  final String room;
  final String professor;
  final String? group; // null = no group label (e.g. makeup class)
  final int occurrence; // the 8 in "(8/30)"
  final int totalOccurrences; // the 30 in "(8/30)"

  /// One class for everyone in the program, whatever its group label says
  /// (e.g. TZK, which FERIT always marks as "…-LV1").
  final bool isForWholeYear;

  /// FERIT's short note next to the subject, e.g. "kontrolna zadaća",
  /// "Nadoknada predavanja" or "Usmeni ispit". null if there's none.
  final String? note;

  /// 45-minute teaching hours, e.g. 4 for 11:30–14:30.
  int get teachingHours => teachingHoursBetween(start, end);

  /// A kolokvij, kontrolna zadaća or exam – highlighted in yellow.
  bool get isRevisionExam => note != null && _examPattern.hasMatch(note!);

  /// "Nadoknada predavanja" etc. – easy to miss, so it gets the blue dot.
  bool get isMakeup => note?.toLowerCase().contains('nadoknad') ?? false;

  /// Everything that counts as "this class changed": two downloads of the
  /// same class have the same id; a moved, new or edited one doesn't.
  /// (The count "8/30" is left out – it changes all the time.)
  String get id => [
    subject,
    type.name,
    start.toUtc().toIso8601String(),
    end.toUtc().toIso8601String(),
    room,
    professor,
    group ?? '',
    note ?? '',
  ].join('|');

  static final _examPattern = RegExp(
    'kolokvij|kontroln|ispit|usmeni',
    caseSensitive: false,
  );

  /// Exact label match; classes without a group label are for everyone.
  bool isForGroups(Set<String> groups) =>
      isForWholeYear || group == null || groups.contains(group);

  /// For saving on the phone: a Map that `jsonEncode` turns into text.
  /// Times are saved in UTC, so they stay right if the phone's time zone
  /// changes (e.g. summer time).
  Map<String, Object?> toJson() => {
    'subject': subject,
    'type': type.name, // 'pr', 'lv', …
    'start': start.toUtc().toIso8601String(),
    'end': end.toUtc().toIso8601String(),
    'room': room,
    'professor': professor,
    'group': group,
    'occurrence': occurrence,
    'totalOccurrences': totalOccurrences,
    'isForWholeYear': isForWholeYear,
    'note': note,
  };

  /// The opposite of [toJson]. Throws if the data doesn't fit, e.g. a file
  /// saved by an older version of the app – the cache then just downloads
  /// the week again.
  factory Lecture.fromJson(Map<String, Object?> json) => Lecture(
    subject: json['subject']! as String,
    type: LectureType.values.byName(json['type']! as String),
    start: DateTime.parse(json['start']! as String).toLocal(),
    end: DateTime.parse(json['end']! as String).toLocal(),
    room: json['room']! as String,
    professor: json['professor']! as String,
    group: json['group'] as String?,
    occurrence: json['occurrence']! as int,
    totalOccurrences: json['totalOccurrences']! as int,
    isForWholeYear: json['isForWholeYear']! as bool,
    note: json['note'] as String?,
  );

  /// What the card and Detalji show in place of the group.
  String get groupLabel =>
      isForWholeYear ? 'Cijela godina' : group ?? '[nepoznata grupa]';

  @override
  String toString() => '$subject (${type.code}) $groupLabel · $room';
}
