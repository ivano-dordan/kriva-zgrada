import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ferit_raspored/models/lecture.dart';
import 'package:ferit_raspored/providers/settings_provider.dart';

Lecture _lecture({
  String room = 'K2-1',
  int occurrence = 8,
  String? note,
  DateTime? start,
}) => Lecture(
  subject: 'Matematika I',
  type: LectureType.pr,
  start: start ?? DateTime(2026, 10, 19, 8),
  end: (start ?? DateTime(2026, 10, 19, 8)).add(const Duration(hours: 2)),
  room: room,
  professor: 'NEKO',
  group: 'IKT-PR',
  occurrence: occurrence,
  totalOccurrences: 30,
  note: note,
);

void main() {
  test('the count changing is not a change, the room is', () {
    expect(_lecture(occurrence: 9).id, _lecture().id);
    expect(_lecture(room: 'K2-12').id, isNot(_lecture().id));
    expect(_lecture(note: 'kolokvij').id, isNot(_lecture().id));
  });

  test('makeup classes are recognized by their note', () {
    expect(_lecture(note: 'Nadoknada predavanja').isMakeup, isTrue);
    expect(_lecture(note: 'kontrolna zadaća').isMakeup, isFalse);
    expect(_lecture().isMakeup, isFalse);
  });

  test('tapped classes are remembered, very old ones dropped', () async {
    final old = _lecture(start: DateTime(2020, 1, 6, 8)).id;
    SharedPreferences.setMockInitialValues({
      'seenLectures': [old],
    });
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    final now = _lecture(start: DateTime.now()).id;
    await container.read(seenLecturesProvider.notifier).markSeen(now);

    expect(container.read(seenLecturesProvider), {now});
    expect(prefs.getStringList('seenLectures'), [now]);
  });
}
