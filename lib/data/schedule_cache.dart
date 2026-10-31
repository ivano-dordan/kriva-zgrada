import 'dart:convert';
import 'dart:io';

import 'package:ferit_raspored/models/week_schedule.dart';

/// Weeks saved on the phone, so the app works offline and doesn't ask
/// FERIT for the same week again and again.
///
/// An `interface class` is a contract: anything that "implements" it must
/// have these methods. The app uses [FileScheduleCache]; tests use
/// [MemoryScheduleCache], which needs no real files.
abstract interface class ScheduleCache {
  /// The saved copy of one week of [studyCode], or null if there's none.
  Future<WeekSchedule?> read(String studyCode, DateTime monday);

  Future<void> write(String studyCode, DateTime monday, WeekSchedule week);
}

/// One JSON file per week, e.g. `3-59_2026-10-19.json` (about 5 KB).
class FileScheduleCache implements ScheduleCache {
  FileScheduleCache(this.directory);

  /// The app's private folder (from path_provider) – other apps can't see
  /// it, and it's deleted when the app is uninstalled.
  final Directory directory;

  File _file(String studyCode, DateTime monday) {
    final day =
        '${monday.year}-'
        '${monday.month.toString().padLeft(2, '0')}-'
        '${monday.day.toString().padLeft(2, '0')}';
    return File('${directory.path}/${studyCode}_$day.json');
  }

  @override
  Future<WeekSchedule?> read(String studyCode, DateTime monday) async {
    final file = _file(studyCode, monday);
    if (!await file.exists()) return null;
    try {
      final json = jsonDecode(await file.readAsString());
      return WeekSchedule.fromJson(json as Map<String, Object?>);
    } catch (_) {
      // Broken or from an older app version: act as if it wasn't saved.
      return null;
    }
  }

  @override
  Future<void> write(
    String studyCode,
    DateTime monday,
    WeekSchedule week,
  ) async {
    await directory.create(recursive: true);
    await _file(studyCode, monday).writeAsString(jsonEncode(week.toJson()));
  }
}

/// Keeps weeks in a Map. For tests.
class MemoryScheduleCache implements ScheduleCache {
  final weeks = <String, WeekSchedule>{};

  @override
  Future<WeekSchedule?> read(String studyCode, DateTime monday) async =>
      weeks['$studyCode $monday'];

  @override
  Future<void> write(
    String studyCode,
    DateTime monday,
    WeekSchedule week,
  ) async => weeks['$studyCode $monday'] = week;
}
