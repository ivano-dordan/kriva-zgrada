import 'package:ferit_raspored/models/lecture.dart';
import 'package:ferit_raspored/utils/dates.dart';

/// One notification to show at [at], e.g. "Za 15 min: Programiranje I".
class Reminder {
  const Reminder({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
  });

  final int id; // the notification's number; all are replaced together
  final DateTime at;
  final String title;
  final String body;
}

/// iOS keeps at most 64 scheduled notifications per app, so stay below.
const maxReminders = 60;

/// Reminders for [lectures] in [myGroups], [minutesBefore] each class.
/// Only ones still in the future (after [now]), soonest first.
List<Reminder> planReminders({
  required Iterable<Lecture> lectures,
  required Set<String> myGroups,
  required int minutesBefore,
  required DateTime now,
}) {
  final upcoming = [
    for (final lecture in lectures)
      if (lecture.isForGroups(myGroups) &&
          lecture.start.subtract(Duration(minutes: minutesBefore)).isAfter(now))
        lecture,
  ]..sort((a, b) => a.start.compareTo(b.start));

  return [
    for (final (i, lecture) in upcoming.take(maxReminders).indexed)
      Reminder(
        id: i,
        at: lecture.start.subtract(Duration(minutes: minutesBefore)),
        title: 'Za $minutesBefore min: ${lecture.subject}',
        body: [
          lecture.type.label,
          if (lecture.room.isNotEmpty) lecture.room,
          '${formatTime(lecture.start)}–${formatTime(lecture.end)}',
          ?lecture.note,
        ].join(' · '),
      ),
  ];
}
