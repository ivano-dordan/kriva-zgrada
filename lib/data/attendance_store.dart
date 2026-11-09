import 'dart:convert';
import 'dart:io';

import 'package:ferit_raspored/models/attendance.dart';

/// Where attendance marks are kept. Like ScheduleCache: the app uses
/// [FileAttendanceStore], tests use [MemoryAttendanceStore].
///
/// Everything is loaded once at start (it's small – a few hundred records
/// a year) and written back whole after each change.
abstract interface class AttendanceStore {
  /// The records that were saved when the store was opened.
  List<AttendanceRecord> get initialRecords;

  Future<void> save(Iterable<AttendanceRecord> records);
}

/// One JSON file, `attendance.json`, in the app's private folder. Not in
/// the schedule cache folder: that one gets cleaned up, this must never be.
/// Android Auto Backup and iCloud device backups include it.
class FileAttendanceStore implements AttendanceStore {
  FileAttendanceStore._(this.file, this.initialRecords);

  /// Reads [file] (a missing or broken file means no records yet).
  static Future<FileAttendanceStore> open(File file) async {
    var records = <AttendanceRecord>[];
    try {
      if (await file.exists()) {
        final json = jsonDecode(await file.readAsString()) as List<Object?>;
        records = [
          for (final item in json)
            AttendanceRecord.fromJson(item! as Map<String, Object?>),
        ];
      }
    } catch (_) {
      // Unreadable: start empty rather than crash. (The broken file stays
      // until the next save replaces it.)
    }
    return FileAttendanceStore._(file, records);
  }

  final File file;

  @override
  final List<AttendanceRecord> initialRecords;

  @override
  Future<void> save(Iterable<AttendanceRecord> records) async {
    final text = jsonEncode([for (final record in records) record.toJson()]);
    // Write a temporary file, then rename it over the real one. A rename
    // is all-or-nothing, so a crash mid-write can't leave half a file and
    // lose every mark.
    final temporary = File('${file.path}.tmp');
    await temporary.parent.create(recursive: true);
    await temporary.writeAsString(text, flush: true);
    await temporary.rename(file.path);
  }
}

/// Keeps records in memory. For tests.
class MemoryAttendanceStore implements AttendanceStore {
  MemoryAttendanceStore([this.initialRecords = const []]);

  @override
  final List<AttendanceRecord> initialRecords;

  List<AttendanceRecord> saved = [];

  @override
  Future<void> save(Iterable<AttendanceRecord> records) async =>
      saved = [...records];
}
