// Moved to their own file; still reachable through this one.
export 'package:ferit_raspored/providers/time_provider.dart'
    show clockProvider, todayProvider;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ferit_raspored/data/ferit_api.dart';
import 'package:ferit_raspored/data/schedule_cache.dart';
import 'package:ferit_raspored/data/schedule_parser.dart';
import 'package:ferit_raspored/data/schedule_repository.dart';
import 'package:ferit_raspored/data/study_parser.dart';
import 'package:ferit_raspored/models/study_program.dart';
import 'package:ferit_raspored/models/week_schedule.dart';
import 'package:ferit_raspored/providers/settings_provider.dart';
import 'package:ferit_raspored/providers/time_provider.dart';
import 'package:ferit_raspored/utils/dates.dart';

/// All study programs, for Korak 1.
final studyProgramsProvider = FutureProvider<List<StudyProgram>>(
  (ref) async => parseStudyPrograms(await fetchStudyListPage()),
  retry: (retryCount, error) => null,
);

/// The day shown in Moji termini.
class SelectedDayNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final today = ref.watch(todayProvider);
    // There's no class on Sunday, so start with next Monday.
    return today.weekday == DateTime.sunday ? addDays(today, 1) : today;
  }

  void select(DateTime day) => state = dateOnly(day);

  /// Swipe left. Skips Sunday: Saturday -> next week's Monday.
  void nextDay() =>
      state = addDays(state, state.weekday == DateTime.saturday ? 2 : 1);

  /// Swipe right. Skips Sunday: Monday -> last week's Saturday.
  void previousDay() =>
      state = addDays(state, state.weekday == DateTime.monday ? -2 : -1);

  /// Same weekday, [weeks] weeks later (negative = earlier).
  void moveWeeks(int weeks) => state = addDays(state, 7 * weeks);
}

final selectedDayProvider = NotifierProvider<SelectedDayNotifier, DateTime>(
  SelectedDayNotifier.new,
);

/// false = Moji termini, true = Svi termini.
class ShowAllNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool showAll) => state = showAll;
}

final showAllProvider = NotifierProvider<ShowAllNotifier, bool>(
  ShowAllNotifier.new,
);

/// Monday of the selected day's week. Picking another day in the same
/// week gives the same Monday, so nothing that watches this rebuilds.
final selectedWeekProvider = Provider<DateTime>(
  (ref) => mondayOf(ref.watch(selectedDayProvider)),
);

/// Weeks saved on the phone. Created in main() (it needs the app's
/// folder), then overridden there – like [sharedPreferencesProvider].
final scheduleCacheProvider = Provider<ScheduleCache>(
  (ref) => throw UnimplementedError('Overridden in main()'),
);

/// Downloads and parses one week from FERIT. A provider, so tests can
/// replace FERIT with a fake.
final weekDownloaderProvider =
    Provider<Future<WeekSchedule> Function(String studyCode, DateTime monday)>(
      (ref) =>
          (studyCode, monday) async =>
              parseWeekSchedule(await fetchSchedulePage(monday, studyCode)),
    );

/// One week of the chosen study, by that week's Monday.
///
/// Two layers of caching: a family keeps each Monday's result in memory
/// while the app runs, and [loadWeek] keeps it on the phone between runs
/// (and for offline use).
final scheduleProvider = FutureProvider.family<WeekSchedule, DateTime>(
  (ref, monday) async {
    final study = ref.watch(studyProvider);
    if (study == null) {
      throw StateError('No study chosen yet');
    }
    return _loadStudyWeek(ref, study.code, monday);
  },
  // No automatic retries: be polite to FERIT, the user can tap "Pokušaj ponovno".
  retry: (retryCount, error) => null,
);

/// One week of [studyCode], cache-first – shared by my study's weeks and
/// the browsed study's weeks.
Future<WeekSchedule> _loadStudyWeek(
  Ref ref,
  String studyCode,
  DateTime monday,
) {
  final download = ref.watch(weekDownloaderProvider);
  return loadWeek(
    cache: ref.watch(scheduleCacheProvider),
    download: () => download(studyCode, monday),
    studyCode: studyCode,
    monday: monday,
    now: DateTime.now(),
  );
}

/// The study I'm looking at through "Pregledaj drugi studij", or null for
/// my own schedule. Not saved: after a restart it's always my own again.
class BrowseStudyNotifier extends Notifier<SavedStudy?> {
  @override
  SavedStudy? build() => null;

  void browse(SavedStudy study) => state = study;

  /// "Natrag na moj raspored".
  void stop() => state = null;
}

final browseStudyProvider = NotifierProvider<BrowseStudyNotifier, SavedStudy?>(
  BrowseStudyNotifier.new,
);

/// The browse view's back button: my own schedule again, at today.
/// Rebuilding the selected day gives its starting value (today, or Monday
/// on a Sunday).
void backToMySchedule(WidgetRef ref) {
  ref.read(browseStudyProvider.notifier).stop();
  ref.invalidate(selectedDayProvider);
}

/// One week of the browsed study. Separate from [scheduleProvider], so
/// everything about MY study (reminders, attendance, the group search)
/// never sees a browsed week.
final browseScheduleProvider = FutureProvider.family<WeekSchedule, DateTime>((
  ref,
  monday,
) async {
  final study = ref.watch(browseStudyProvider);
  if (study == null) {
    throw StateError('Not browsing');
  }
  return _loadStudyWeek(ref, study.code, monday);
}, retry: (retryCount, error) => null);

/// The week shown in Dan: the browsed study's while browsing, else mine.
FutureProvider<WeekSchedule> shownWeekProvider(
  SavedStudy? browsing,
  DateTime monday,
) => browsing == null
    ? scheduleProvider(monday)
    : browseScheduleProvider(monday);

/// Pull-to-refresh: downloads [monday]'s week from FERIT right now (even if
/// the saved copy is fresh) and saves it, then reloads the provider, which
/// finds the new copy on the phone. Offline, the old copy stays. Refreshes
/// the browsed study while browsing.
Future<void> refreshWeek(WidgetRef ref, DateTime monday) async {
  final browsing = ref.read(browseStudyProvider);
  final study = browsing ?? ref.read(studyProvider);
  if (study == null) return;
  final download = ref.read(weekDownloaderProvider);
  final shown = shownWeekProvider(browsing, monday);
  try {
    await loadWeek(
      cache: ref.read(scheduleCacheProvider),
      download: () => download(study.code, monday),
      studyCode: study.code,
      monday: monday,
      now: DateTime.now(),
      forceDownload: true,
    );
    ref.invalidate(shown);
    // Wait for it, so the pull-to-refresh spinner stays until it's shown.
    await ref.read(shown.future);
  } catch (_) {
    // Offline with nothing saved: the screen keeps showing the error.
  }
}

/// The week the user is looking at right now.
final selectedWeekScheduleProvider = FutureProvider<WeekSchedule>(
  (ref) => ref.watch(scheduleProvider(ref.watch(selectedWeekProvider)).future),
  retry: (retryCount, error) => null,
);
