enum StudyCategory {
  undergraduate('Sveučilišni prijediplomski', 'Sveuč. prijediplomski'),
  graduate('Sveučilišni diplomski', 'Sveuč. diplomski'),
  professional('Stručni prijediplomski', 'Stručni prijediplomski'),
  bridging('Razlikovne obveze', 'Razlikovne obveze');

  const StudyCategory(this.label, this.shortLabel);

  final String label;
  final String shortLabel; // for the header chip's second line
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

  /// Second line of the header chip, e.g. "Sveuč. prijediplomski · Računarstvo".
  String get subtitle => '${category.shortLabel} · $name';

  /// The heading as FERIT writes it, e.g. "Sveučilišni prijediplomski
  /// studij Računarstvo" (the parser cut the prefix off; this puts it back).
  String get fullName => switch (category) {
    StudyCategory.undergraduate => 'Sveučilišni prijediplomski studij $name',
    StudyCategory.graduate => 'Sveučilišni diplomski studij $name',
    StudyCategory.professional => 'Stručni studij $name',
    StudyCategory.bridging => 'Razlikovne obveze, $name',
  };
}
