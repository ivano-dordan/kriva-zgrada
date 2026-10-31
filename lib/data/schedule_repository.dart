import 'package:ferit_raspored/data/schedule_cache.dart';
import 'package:ferit_raspored/models/week_schedule.dart';
import 'package:ferit_raspored/utils/dates.dart';

/// How long a saved copy of this or a future week counts as up to date.
/// After that the app asks FERIT again (e.g. for new makeup classes).
const freshFor = Duration(hours: 3);

/// One week of [studyCode]: from the phone if the saved copy is up to date,
/// otherwise from FERIT (and saved). Without internet, an older saved copy
/// is better than nothing, so it's returned marked as offline.
///
/// [forceDownload] (pull-to-refresh) asks FERIT even if the saved copy is
/// up to date.
///
/// [download] is passed in, and [now] too, so tests can pretend to be
/// offline or at any time of day.
Future<WeekSchedule> loadWeek({
  required ScheduleCache cache,
  required Future<WeekSchedule> Function() download,
  required String studyCode,
  required DateTime monday,
  required DateTime now,
  bool forceDownload = false,
}) async {
  final saved = await cache.read(studyCode, monday);
  if (saved != null && !forceDownload && _isUpToDate(saved, monday, now)) {
    return saved;
  }

  final WeekSchedule week;
  try {
    week = (await download()).copyWith(savedAt: now);
  } catch (_) {
    if (saved != null) return saved.copyWith(isOffline: true);
    rethrow; // nothing saved: the screen shows the error
  }
  try {
    await cache.write(studyCode, monday, week);
  } catch (_) {
    // Couldn't save (e.g. phone full): still show what we downloaded.
  }
  return week;
}

bool _isUpToDate(WeekSchedule saved, DateTime monday, DateTime now) {
  final savedAt = saved.savedAt;
  if (savedAt == null) return false;
  // Saved after the week had ended: FERIT won't change it any more.
  if (savedAt.isAfter(addDays(monday, 7))) return true;
  return now.difference(savedAt) < freshFor;
}
