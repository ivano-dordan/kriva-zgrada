import 'package:flutter/material.dart';

import 'package:ferit_raspored/models/attendance.dart';
import 'package:ferit_raspored/models/lecture.dart';
import 'package:ferit_raspored/theme/lecture_type_colors.dart';

/// Red for "below 70 %": the bar, the warning and the numbers.
const attendanceWarningColor = Color(0xFFB3261E);
const _barTrack = Color(0xFFE3E8F2);

/// "PR" in the type's colors.
class TypeBadge extends StatelessWidget {
  const TypeBadge(this.type, {super.key, this.background});

  final LectureType type;

  /// Defaults to the type's light color; white on a colored card.
  final Color? background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background ?? type.background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        type.code,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: type.labelColor,
        ),
      ),
    );
  }
}

/// 6 px bar: attended share of the counted hours, in the type's color
/// (red below 70 %).
class AttendanceBar extends StatelessWidget {
  const AttendanceBar({super.key, required this.summary, required this.type});

  final AttendanceSummary summary;
  final LectureType type;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: LinearProgressIndicator(
        value: (summary.percent ?? 0) / 100,
        minHeight: 6,
        color: summary.isBelowThreshold
            ? attendanceWarningColor
            : type.labelColor,
        backgroundColor: _barTrack,
      ),
    );
  }
}

/// "⚠ Ispod 70 %" in red.
class LowAttendanceWarning extends StatelessWidget {
  const LowAttendanceWarning({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.warning_amber_rounded,
          size: 16,
          color: attendanceWarningColor,
        ),
        SizedBox(width: 4),
        Text(
          'Ispod $attendanceThreshold %',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: attendanceWarningColor,
          ),
        ),
      ],
    );
  }
}

/// "75 %", or "–" while nothing counts yet.
String percentText(AttendanceSummary summary) =>
    summary.percent == null ? '–' : '${summary.percent} %';
