enum StudyCategory {
  undergraduate('Sveučilišni prijediplomski'),
  graduate('Sveučilišni diplomski'),
  professional('Stručni studiji'),
  bridging('Razlikovne obveze');

  const StudyCategory(this.label);

  final String label;
}

/// One link in "ODABIR STUDIJA I GODINE", e.g. "3.g. PI" -> 3-59.
class StudyOption {
  const StudyOption({
    required this.code,
    required this.year,
    required this.track,
  });

  final String code; // '3-59', used in the schedule URL
  final int year; // 3
  final String track; // 'PI' (smjer), '' if the program has none
}

/// One study program, e.g. "Računarstvo" with all its years and tracks.
class StudyProgram {
  const StudyProgram({
    required this.category,
    required this.name,
    required this.options,
  });

  final StudyCategory category;
  final String name;
  final List<StudyOption> options;

  List<int> get years =>
      options.map((option) => option.year).toSet().toList()..sort();

  List<StudyOption> optionsForYear(int year) =>
      options.where((option) => option.year == year).toList();

  /// Short name for headers, e.g. "PI 3. godina", "Računarstvo 1. godina"
  /// or "Računarstvo (stari) 3. godina".
  String displayName(StudyOption option) {
    final track = option.track;
    final prefix = switch (track) {
      '' => name,
      _ when track.startsWith('(') => '$name $track',
      _ => track,
    };
    return '$prefix ${option.year}. godina';
  }
}
