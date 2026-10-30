import 'package:ferit_raspored/models/lecture.dart';

/// Everything one downloaded schedule page tells us about its week.
class WeekSchedule {
  const WeekSchedule({required this.lectures, this.weekLabel});

  final List<Lecture> lectures;
  final String? weekLabel; // "4. nastavni tj.", null if the page has none
}
