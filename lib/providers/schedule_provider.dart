import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ferit_raspored/data/ferit_api.dart';
import 'package:ferit_raspored/data/schedule_parser.dart';
import 'package:ferit_raspored/data/study_parser.dart';
import 'package:ferit_raspored/models/study_program.dart';
import 'package:ferit_raspored/models/week_schedule.dart';
import 'package:ferit_raspored/providers/settings_provider.dart';
import 'package:ferit_raspored/utils/dates.dart';

/// All study programs, for Korak 1.
final studyProgramsProvider = FutureProvider<List<StudyProgram>>(
  (ref) async => parseStudyPrograms(await fetchStudyListPage()),
  retry: (retryCount, error) => null,
);

/// "Today". A provider so tests can pretend it's a different day.
final todayProvider = Provider<DateTime>((ref) => dateOnly(DateTime.now()));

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

/// One week of the chosen study, by that week's Monday.
///
/// A family keeps a separate cached result per Monday, so going back to a
/// week you've already seen doesn't download it again.
final scheduleProvider = FutureProvider.family<WeekSchedule, DateTime>(
  (ref, monday) async {
    final study = ref.watch(studyProvider);
    if (study == null) {
      throw StateError('No study chosen yet');
    }
    final html = await fetchSchedulePage(monday, study.code);
    return parseWeekSchedule(html);
  },
  // No automatic retries: be polite to FERIT, the user can tap "Pokušaj ponovno".
  retry: (retryCount, error) => null,
);

/// The week the user is looking at right now.
final selectedWeekScheduleProvider = FutureProvider<WeekSchedule>(
  (ref) => ref.watch(scheduleProvider(ref.watch(selectedWeekProvider)).future),
  retry: (retryCount, error) => null,
);
