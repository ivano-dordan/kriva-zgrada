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

  /// A kolokvij, kontrolna zadaća or exam – highlighted in yellow.
  bool get isRevisionExam => note != null && _examPattern.hasMatch(note!);

  static final _examPattern = RegExp(
    'kolokvij|kontroln|ispit|usmeni',
    caseSensitive: false,
  );

  /// Exact label match; classes without a group label are for everyone.
  bool isForGroups(Set<String> groups) =>
      isForWholeYear || group == null || groups.contains(group);

  /// What the card and Detalji show in place of the group.
  String get groupLabel =>
      isForWholeYear ? 'Cijela godina' : group ?? '[nepoznata grupa]';

  @override
  String toString() => '$subject (${type.code}) $groupLabel · $room';
}
