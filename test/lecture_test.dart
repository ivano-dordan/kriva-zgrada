import 'package:flutter_test/flutter_test.dart';

import 'package:ferit_raspored/models/lecture.dart';

void main() {
  test('class type from a group label', () {
    expect(LectureType.fromGroupLabel('PI-PR'), LectureType.pr);
    expect(LectureType.fromGroupLabel('PI-PR1'), LectureType.pr);
    expect(LectureType.fromGroupLabel('IKT-AV2'), LectureType.av);
    expect(LectureType.fromGroupLabel('PI-LV5'), LectureType.lv);
    expect(LectureType.fromGroupLabel('IKT-KV2'), LectureType.kv);
    expect(LectureType.fromGroupLabel('nešto'), LectureType.unknown);
  });
}
