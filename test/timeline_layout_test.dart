import 'package:flutter_test/flutter_test.dart';

import 'package:ferit_raspored/models/lecture.dart';
import 'package:ferit_raspored/utils/timeline_layout.dart';

Lecture _lecture(String group, int startHour, int endHour) => Lecture(
  subject: 'Predmet',
  type: LectureType.lv,
  start: DateTime(2026, 10, 19, startHour),
  end: DateTime(2026, 10, 19, endHour),
  room: 'K2-12',
  professor: '',
  group: group,
  occurrence: 1,
  totalOccurrences: 15,
);

/// group -> (column, columnCount), easier to compare than PlacedLecture.
Map<String, (int, int)> _layout(List<Lecture> lectures) => {
  for (final placed in layoutColumns(lectures))
    placed.lecture.group!: (placed.column, placed.columnCount),
};

void main() {
  test('classes that do not overlap each get the full width', () {
    expect(_layout([_lecture('A', 8, 10), _lecture('B', 10, 12)]), {
      'A': (0, 1),
      'B': (0, 1),
    });
  });

  test('two classes at the same time go 50% / 50%', () {
    expect(_layout([_lecture('A', 11, 13), _lecture('B', 11, 13)]), {
      'A': (0, 2),
      'B': (1, 2),
    });
  });

  test('a freed column is reused inside the same cluster', () {
    // A 8–12 overlaps B 8–10 and C 10–12; C can take B's column.
    expect(
      _layout([
        _lecture('A', 8, 12),
        _lecture('B', 8, 10),
        _lecture('C', 10, 12),
      ]),
      {'A': (0, 2), 'B': (1, 2), 'C': (1, 2)},
    );
  });

  test('a later class after the cluster ends starts fresh', () {
    expect(
      _layout([
        _lecture('A', 8, 10),
        _lecture('B', 9, 11),
        _lecture('C', 12, 14),
      ]),
      {'A': (0, 2), 'B': (1, 2), 'C': (0, 1)},
    );
  });
}
