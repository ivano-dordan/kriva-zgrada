import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ferit_raspored/data/ferit_api.dart';
import 'package:ferit_raspored/data/schedule_parser.dart';
import 'package:ferit_raspored/models/lecture.dart';
import 'package:ferit_raspored/providers/settings_provider.dart';

// Hardcoded until Korak 1 saves the chosen study (next step).
const studyCode = '3-59';

/// Every class of the current week for the study program.
///
/// Downloaded once and kept in memory, so changing screens doesn't refetch.
final scheduleProvider = FutureProvider<List<Lecture>>(
  (ref) async {
    final html = await fetchSchedulePage(DateTime.now(), studyCode);
    return parseSchedule(html);
  },
  // No automatic retries: be polite to FERIT, the user can tap "Pokušaj ponovno".
  retry: (retryCount, error) => null,
);

/// Only the classes for my groups. Classes without a group are for everyone.
final myLecturesProvider = FutureProvider<List<Lecture>>(
  (ref) async {
    final myGroups = ref.watch(myGroupsProvider) ?? {};
    final lectures = await ref.watch(scheduleProvider.future);
    return lectures
        .where(
          (lecture) =>
              lecture.group == null || myGroups.contains(lecture.group),
        )
        .toList();
  },
  retry: (retryCount, error) => null,
);
