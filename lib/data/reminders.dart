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

/// The evening reminder about the next day goes out at this hour.
const eveningHour = 20;

/// "15 min" or "1 h" – for the chips and the reminder titles.
String minutesLabel(int minutes) =>
    minutes % 60 == 0 ? '${minutes ~/ 60} h' : '$minutes min';

/// All reminders to schedule, soonest first, at most [maxReminders]:
///
/// - one [minutesBefore] each of my classes in [lectures];
/// - every evening at 20:00, the next day's first class ("Sutra: …") or
///   "Sutra nemaš nastave" – for each of [days] (only days whose schedule
///   is known, so "no classes" is true). Never on Saturday evening.
///
/// Only ones still ahead of [now].
List<Reminder> planReminders({
  required Iterable<Lecture> lectures,
  required Set<String> myGroups,
  required int minutesBefore,
  required DateTime now,
  Iterable<DateTime> days = const [],
}) {
  final mine = [
    for (final lecture in lectures)
      if (lecture.isForGroups(myGroups)) lecture,
  ]..sort((a, b) => a.start.compareTo(b.start));

  final drafts =
      <({DateTime at, String title, String body})>[
          for (final lecture in mine)
            (
              at: lecture.start.subtract(Duration(minutes: minutesBefore)),
              title: 'Za ${minutesLabel(minutesBefore)}: ${lecture.subject}',
              body: _details(lecture),
            ),
          // No classes on Sunday, so no "Sutra" on Saturday evening.
          for (final day in days)
            if (day.weekday != DateTime.sunday) _evening(day, mine),
        ].where((draft) => draft.at.isAfter(now)).toList()
        ..sort((a, b) => a.at.compareTo(b.at));

  return [
    for (final (i, draft) in drafts.take(maxReminders).indexed)
      Reminder(id: i, at: draft.at, title: draft.title, body: draft.body),
  ];
}

/// The day before [day] at 20:00: its first class of mine, or none.
({DateTime at, String title, String body}) _evening(
  DateTime day,
  List<Lecture> mine,
) {
  final at = DateTime(day.year, day.month, day.day - 1, eveningHour);
  final first = mine.where((lecture) => isSameDay(lecture.start, day));
  if (first.firstOrNull case final lecture?) {
    return (
      at: at,
      title: 'Sutra: ${lecture.subject} u ${formatTime(lecture.start)}',
      body: _details(lecture),
    );
  }
  return (
    at: at,
    title: 'Sutra nemaš nastave',
    body: 'Slobodan dan za tvoje grupe.',
  );
}

/// "Laboratorijske vježbe · K3-12 · 09:30–11:00 · note".
String _details(Lecture lecture) => [
  lecture.type.label,
  if (lecture.room.isNotEmpty) lecture.room,
  '${formatTime(lecture.start)}–${formatTime(lecture.end)}',
  ?lecture.note,
].join(' · ');
