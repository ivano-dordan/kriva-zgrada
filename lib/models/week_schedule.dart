import 'package:ferit_raspored/models/lecture.dart';

/// Everything one downloaded schedule page tells us about its week.
class WeekSchedule {
  const WeekSchedule({required this.lectures, this.weekLabel});

  final List<Lecture> lectures;
  final String? weekLabel; // "4. nastavni tj.", null if the page has none

  /// "5. nastavni tj." – a week of the semester's classes.
  bool get isTeachingWeek => weekLabel?.contains('nastavni') ?? false;

  /// "1. ispitni tj." – exams, so the semester's classes are over (or
  /// haven't started yet). Holidays are neither ("2026.g. 53.tj").
  bool get isExamWeek => weekLabel?.contains('ispitni') ?? false;
}
