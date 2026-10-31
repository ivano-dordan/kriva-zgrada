import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ferit_raspored/models/lecture.dart';
import 'package:ferit_raspored/models/week_schedule.dart';
import 'package:ferit_raspored/providers/schedule_provider.dart';
import 'package:ferit_raspored/providers/settings_provider.dart';
import 'package:ferit_raspored/utils/dates.dart';

/// Groups found so far while walking through the semester's weeks.
class SemesterGroups {
  const SemesterGroups(this.groups, {required this.isDone});

  /// Group label -> the type of its classes ("PI-LV1" -> LV).
  final Map<String, LectureType> groups;

  /// false while more weeks are still being downloaded.
  final bool isDone;
}

/// Upper limit of extra weeks to download (a semester is 15 teaching weeks
/// plus a couple of holiday weeks), in case the labels ever change.
const _maxExtraWeeks = 24;

/// Every group of the chosen study in the current semester, not just this
/// week's (e.g. KV groups start only in week 12).
///
/// Starting from this week, it goes back one week at a time until an exam
/// week, then forward the same way. Weeks are downloaded one after another,
/// never all at once, to be polite to FERIT. Each one goes through
/// [scheduleProvider], so it's cached and the Dan screen reuses it.
///
/// `async*` makes this a Stream: every `yield` sends the groups found so
/// far, so Korak 3 can show them while the rest are still loading.
final semesterGroupsProvider = StreamProvider<SemesterGroups>((ref) async* {
  ref.watch(studyProvider); // another study -> start again
  final thisMonday = mondayOf(ref.watch(todayProvider));
  final found = <String, LectureType>{};

  void addGroups(WeekSchedule week) {
    for (final lecture in week.lectures) {
      if (lecture.group case final group?) {
        found.putIfAbsent(group, () => lecture.type);
      }
    }
  }

  // This week has to work; if it fails, Korak 3 shows the error.
  final thisWeek = await ref.read(scheduleProvider(thisMonday).future);
  if (!ref.mounted) return;
  addGroups(thisWeek);
  // Holidays or exams: there's no semester around us to walk through.
  if (!thisWeek.isTeachingWeek) {
    yield SemesterGroups(found, isDone: true);
    return;
  }
  yield SemesterGroups({...found}, isDone: false);

  var downloaded = 0;
  for (final step in [-7, 7]) {
    var monday = addDays(thisMonday, step);
    while (downloaded < _maxExtraWeeks) {
      downloaded++;
      final WeekSchedule week;
      try {
        week = await ref.read(scheduleProvider(monday).future);
      } catch (_) {
        break; // e.g. no internet: keep what we have
      }
      // The user left or changed study while we were waiting.
      if (!ref.mounted) return;
      if (week.isExamWeek) break;
      addGroups(week);
      // A copy, so the screen gets a new map it can tell apart.
      yield SemesterGroups({...found}, isDone: false);
      monday = addDays(monday, step);
    }
  }
  yield SemesterGroups(found, isDone: true);
}, retry: (retryCount, error) => null);
