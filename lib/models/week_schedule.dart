import 'package:ferit_raspored/models/lecture.dart';

/// Everything one downloaded schedule page tells us about its week.
class WeekSchedule {
  const WeekSchedule({
    required this.lectures,
    this.weekLabel,
    this.savedAt,
    this.isOffline = false,
    this.newIds = const {},
  });

  final List<Lecture> lectures;
  final String? weekLabel; // "4. nastavni tj.", null if the page has none

  /// When this week was downloaded from FERIT (null = not known).
  final DateTime? savedAt;

  /// true: the download failed, so this is the copy saved on the phone.
  final bool isOffline;

  /// [Lecture.id]s of classes that are new or changed since an earlier
  /// download of this week – they get the blue dot until tapped.
  final Set<String> newIds;

  /// "5. nastavni tj." – a week of the semester's classes.
  bool get isTeachingWeek => weekLabel?.contains('nastavni') ?? false;

  /// "1. ispitni tj." – exams, so the semester's classes are over (or
  /// haven't started yet). Holidays are neither ("2026.g. 53.tj").
  bool get isExamWeek => weekLabel?.contains('ispitni') ?? false;

  /// The same week with [savedAt] and/or [isOffline] changed.
  WeekSchedule copyWith({
    DateTime? savedAt,
    bool? isOffline,
    Set<String>? newIds,
  }) => WeekSchedule(
    lectures: lectures,
    weekLabel: weekLabel,
    savedAt: savedAt ?? this.savedAt,
    isOffline: isOffline ?? this.isOffline,
    newIds: newIds ?? this.newIds,
  );

  Map<String, Object?> toJson() => {
    'weekLabel': weekLabel,
    'savedAt': savedAt?.toUtc().toIso8601String(),
    'newIds': newIds.toList(),
    'lectures': [for (final lecture in lectures) lecture.toJson()],
  };

  factory WeekSchedule.fromJson(Map<String, Object?> json) => WeekSchedule(
    weekLabel: json['weekLabel'] as String?,
    savedAt: switch (json['savedAt']) {
      final String time => DateTime.parse(time).toLocal(),
      _ => null,
    },
    // Missing in files saved before this field existed.
    newIds: {...?(json['newIds'] as List<Object?>?)?.cast<String>()},
    lectures: [
      for (final lecture in json['lectures']! as List<Object?>)
        Lecture.fromJson(lecture! as Map<String, Object?>),
    ],
  );
}
