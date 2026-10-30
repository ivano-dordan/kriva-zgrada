import 'package:flutter/material.dart';

import 'package:ferit_raspored/models/lecture.dart';

// Class-type colors from the design (CLAUDE.md).
extension LectureTypeColors on LectureType {
  Color get background => switch (this) {
    LectureType.pr => const Color(0xFFDDF4EA),
    LectureType.av => const Color(0xFFE0E9FF),
    LectureType.lv => const Color(0xFFFFE0D2),
    LectureType.kv => const Color(0xFFFFF0B3),
    LectureType.unknown => const Color(0xFFE4E7EC), // grey
  };

  Color get labelColor => switch (this) {
    LectureType.pr => const Color(0xFF0B5A3E),
    LectureType.av => const Color(0xFF1A45B8),
    LectureType.lv => const Color(0xFF8F3208),
    LectureType.kv => const Color(0xFF6B4E00),
    LectureType.unknown => const Color(0xFF52607A),
  };
}
