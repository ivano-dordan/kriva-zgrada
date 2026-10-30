enum LectureType {
  pr('PR', 'Predavanja'),
  av('AV', 'Auditorne vježbe'),
  lv('LV', 'Laboratorijske vježbe'),
  kv('KV', 'Konstrukcijske vježbe'),
  unknown('?', 'Nepoznato');

  const LectureType(this.code, this.label);

  final String code;
  final String label;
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

  /// Exact label match; classes without a group label are for everyone.
  bool isForGroups(Set<String> groups) =>
      group == null || groups.contains(group);

  @override
  String toString() =>
      '$subject (${type.code}) ${group ?? '[nepoznata grupa]'} · $room';
}
