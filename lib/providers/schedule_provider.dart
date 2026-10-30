import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ferit_raspored/data/ferit_api.dart';
import 'package:ferit_raspored/data/schedule_parser.dart';
import 'package:ferit_raspored/data/study_parser.dart';
import 'package:ferit_raspored/models/lecture.dart';
import 'package:ferit_raspored/models/study_program.dart';
import 'package:ferit_raspored/providers/settings_provider.dart';

/// All study programs, for Korak 1.
final studyProgramsProvider = FutureProvider<List<StudyProgram>>(
  (ref) async => parseStudyPrograms(await fetchStudyListPage()),
  retry: (retryCount, error) => null,
);

/// Every class of the current week for the chosen study program.
///
/// Downloaded once and kept in memory, so changing screens doesn't refetch.
/// Choosing a different study downloads that study's schedule.
final scheduleProvider = FutureProvider<List<Lecture>>(
  (ref) async {
    final study = ref.watch(studyProvider);
    if (study == null) {
      throw StateError('No study chosen yet');
    }
    final html = await fetchSchedulePage(DateTime.now(), study.code);
    return parseSchedule(html);
  },
  // No automatic retries: be polite to FERIT, the user can tap "Pokušaj ponovno".
  retry: (retryCount, error) => null,
);

/// Only the classes for my groups. Classes without a group are for everyone.
final myLecturesProvider = FutureProvider<List<Lecture>>((ref) async {
  final myGroups = ref.watch(myGroupsProvider) ?? {};
  final lectures = await ref.watch(scheduleProvider.future);
  return lectures
      .where(
        (lecture) => lecture.group == null || myGroups.contains(lecture.group),
      )
      .toList();
}, retry: (retryCount, error) => null);
