import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:ferit_raspored/data/attendance_store.dart';
import 'package:ferit_raspored/data/dummy_lectures.dart';
import 'package:ferit_raspored/models/attendance.dart';

void main() {
  late Directory folder;
  late File file;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('attendance_test');
    file = File('${folder.path}/attendance.json');
  });
  tearDown(() => folder.deleteSync(recursive: true));

  final record = AttendanceRecord.forLecture(
    studyCode: '3-59',
    lecture: dummyLectures.first,
    status: AttendanceStatus.prisutan,
  );

  test('no file yet: no records', () async {
    expect((await FileAttendanceStore.open(file)).initialRecords, isEmpty);
  });

  test('reads back what it saved, without leaving a temp file', () async {
    await (await FileAttendanceStore.open(file)).save([record]);

    final reopened = await FileAttendanceStore.open(file);
    expect(reopened.initialRecords.single.key, record.key);
    expect(reopened.initialRecords.single.status, AttendanceStatus.prisutan);
    expect(File('${file.path}.tmp').existsSync(), isFalse);
  });

  test('a broken file means no records instead of a crash', () async {
    file.writeAsStringSync('[{"not": "a record"');
    expect((await FileAttendanceStore.open(file)).initialRecords, isEmpty);
  });
}
