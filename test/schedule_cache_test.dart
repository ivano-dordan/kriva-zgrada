import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:ferit_raspored/data/schedule_cache.dart';
import 'package:ferit_raspored/data/schedule_repository.dart';
import 'package:ferit_raspored/models/lecture.dart';
import 'package:ferit_raspored/models/week_schedule.dart';

final _lecture = Lecture(
  subject: 'Matematika I',
  type: LectureType.av,
  start: DateTime(2026, 11, 26, 13, 15),
  end: DateTime(2026, 11, 26, 14, 45),
  room: 'K2-1',
  professor: 'HREHOROVIĆ IVAN',
  group: 'IKT-AV',
  occurrence: 18,
  totalOccurrences: 30,
  note: 'kontrolna zadaća',
);

final _week = WeekSchedule(lectures: [_lecture], weekLabel: '9. nastavni tj.');

final _monday = DateTime(2026, 11, 23);

void main() {
  group('JSON', () {
    test('a week survives being saved as text and read back', () {
      final text = jsonEncode(_week.copyWith(savedAt: _monday).toJson());
      final back = WeekSchedule.fromJson(
        jsonDecode(text) as Map<String, Object?>,
      );

      expect(back.weekLabel, '9. nastavni tj.');
      expect(back.savedAt, _monday);
      final lecture = back.lectures.single;
      expect(lecture.subject, 'Matematika I');
      expect(lecture.type, LectureType.av);
      expect(lecture.start, _lecture.start);
      expect(lecture.end, _lecture.end);
      expect(lecture.group, 'IKT-AV');
      expect(lecture.occurrence, 18);
      expect(lecture.totalOccurrences, 30);
      expect(lecture.isForWholeYear, isFalse);
      expect(lecture.note, 'kontrolna zadaća');
    });

    test('new ids survive too', () {
      final text = jsonEncode(_week.copyWith(newIds: {_lecture.id}).toJson());
      final back = WeekSchedule.fromJson(
        jsonDecode(text) as Map<String, Object?>,
      );
      expect(back.newIds, {_lecture.id});
    });
  });

  group('FileScheduleCache', () {
    late Directory folder;
    late FileScheduleCache cache;

    // A fresh temporary folder for every test, deleted afterwards.
    setUp(() {
      folder = Directory.systemTemp.createTempSync('cache_test');
      cache = FileScheduleCache(Directory('${folder.path}/schedule'));
    });
    tearDown(() => folder.deleteSync(recursive: true));

    test('reads back what it wrote, per study and week', () async {
      expect(await cache.read('1-65', _monday), isNull);

      await cache.write('1-65', _monday, _week);

      final read = await cache.read('1-65', _monday);
      expect(read?.lectures.single.subject, 'Matematika I');
      expect(await cache.read('3-59', _monday), isNull); // other study
    });

    test('cleanup deletes only weeks before the cutoff', () async {
      final old = DateTime(2025, 9, 29);
      await cache.write('1-65', old, _week);
      await cache.write('3-59', old, _week); // any study
      await cache.write('1-65', _monday, _week);
      File('${folder.path}/schedule/notes.txt').writeAsStringSync('x');

      await cache.deleteWeeksBefore(DateTime(2026, 1, 1));

      expect(await cache.read('1-65', old), isNull);
      expect(await cache.read('3-59', old), isNull);
      expect(await cache.read('1-65', _monday), isNotNull);
      // Files that aren't saved weeks are left alone.
      expect(File('${folder.path}/schedule/notes.txt').existsSync(), isTrue);
    });

    test('cleanup with nothing saved yet does nothing', () async {
      await cache.deleteWeeksBefore(DateTime(2026, 1, 1));
    });

    test('a broken file counts as not saved', () async {
      await cache.write('1-65', _monday, _week);
      File('${folder.path}/schedule/1-65_2026-11-23.json')
          .writeAsStringSync('{not json');

      expect(await cache.read('1-65', _monday), isNull);
    });
  });

  group('loadWeek', () {
    late MemoryScheduleCache cache;
    late int downloads;

    setUp(() {
      cache = MemoryScheduleCache();
      downloads = 0;
    });

    Future<WeekSchedule> load({required DateTime now, bool offline = false}) =>
        loadWeek(
          cache: cache,
          download: () async {
            downloads++;
            if (offline) throw const SocketException('no internet');
            return _week;
          },
          studyCode: '1-65',
          monday: _monday,
          now: now,
        );

    // Tuesday of that week, 10:00.
    final tuesday = DateTime(2026, 11, 24, 10);

    test('nothing saved: downloads and saves it', () async {
      final week = await load(now: tuesday);

      expect(downloads, 1);
      expect(week.savedAt, tuesday);
      expect(week.isOffline, isFalse);
      expect((await cache.read('1-65', _monday))?.savedAt, tuesday);
    });

    test('saved less than 3 hours ago: no download', () async {
      await load(now: tuesday);
      final week = await load(now: tuesday.add(const Duration(hours: 2)));

      expect(downloads, 1);
      expect(week.savedAt, tuesday);
    });

    test('saved more than 3 hours ago: downloads again', () async {
      await load(now: tuesday);
      await load(now: tuesday.add(const Duration(hours: 4)));

      expect(downloads, 2);
    });

    test('pull-to-refresh downloads even a fresh copy', () async {
      await load(now: tuesday);
      await loadWeek(
        cache: cache,
        download: () async {
          downloads++;
          return _week;
        },
        studyCode: '1-65',
        monday: _monday,
        now: tuesday.add(const Duration(minutes: 5)),
        forceDownload: true,
      );

      expect(downloads, 2);
    });

    test('marks new and changed classes, not on the first download', () async {
      // First download: nothing to compare with.
      expect((await load(now: tuesday)).newIds, isEmpty);

      // FERIT moves the class to another room and adds a makeup class.
      final moved = Lecture(
        subject: _lecture.subject,
        type: _lecture.type,
        start: _lecture.start,
        end: _lecture.end,
        room: 'K2-12',
        professor: _lecture.professor,
        group: _lecture.group,
        occurrence: _lecture.occurrence,
        totalOccurrences: _lecture.totalOccurrences,
        note: _lecture.note,
      );
      final changed = await loadWeek(
        cache: cache,
        download: () async => WeekSchedule(lectures: [moved]),
        studyCode: '1-65',
        monday: _monday,
        now: tuesday.add(const Duration(hours: 4)),
      );
      expect(changed.newIds, {moved.id});

      // Downloaded again, unchanged: still new (not tapped yet).
      final again = await loadWeek(
        cache: cache,
        download: () async => WeekSchedule(lectures: [moved]),
        studyCode: '1-65',
        monday: _monday,
        now: tuesday.add(const Duration(hours: 8)),
      );
      expect(again.newIds, {moved.id});
    });

    test('saved after the week ended: never downloaded again', () async {
      final nextWeek = DateTime(2026, 12, 1);
      await load(now: nextWeek);
      await load(now: DateTime(2027, 1, 20));

      expect(downloads, 1);
    });

    test('offline with a saved copy: shows it, marked offline', () async {
      await load(now: tuesday);
      final week = await load(
        now: tuesday.add(const Duration(days: 1)),
        offline: true,
      );

      expect(week.isOffline, isTrue);
      expect(week.savedAt, tuesday); // when it was really downloaded
      expect(week.lectures.single.subject, 'Matematika I');
    });

    test('offline with nothing saved: the error goes through', () async {
      expect(
        () => load(now: tuesday, offline: true),
        throwsA(isA<SocketException>()),
      );
    });
  });
}
