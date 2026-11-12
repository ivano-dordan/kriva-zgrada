import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ferit_raspored/models/attendance.dart';
import 'package:ferit_raspored/models/lecture.dart';
import 'package:ferit_raspored/providers/attendance_provider.dart';
import 'package:ferit_raspored/theme/app_colors.dart';
import 'package:ferit_raspored/theme/lecture_type_colors.dart';
import 'package:ferit_raspored/utils/dates.dart';
import 'package:ferit_raspored/utils/teaching_hours.dart';
import 'package:ferit_raspored/widgets/app_header.dart';
import 'package:ferit_raspored/widgets/attendance_widgets.dart';
import 'package:ferit_raspored/widgets/lecture_details_dialog.dart';

const _presentColor = Color(0xFF0B5A3E);
const _partlyFill = Color(0xFFBFE6D1);

/// Prisutnost of one subject + type: the summary, then every class of this
/// semester – marked ones and ones still to mark. Tap a row to fix it.
class AttendanceSubjectScreen extends ConsumerWidget {
  const AttendanceSubjectScreen({
    super.key,
    required this.subject,
    required this.type,
  });

  final String subject;
  final LectureType type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entry = ref
        .watch(semesterAttendanceProvider)
        .where((e) => e.subject == subject && e.type == type)
        .firstOrNull;
    final records = entry?.records ?? [];
    final summary = AttendanceSummary.of(records);
    // Shown as soon as the weeks are read; until then just the marked ones.
    final unmarked =
        ref.watch(unmarkedClassesProvider((subject, type))).value ?? [];

    final rows = [
      for (final record in records) (record.toLecture(), record),
      for (final lecture in unmarked) (lecture, null),
    ]..sort((a, b) => a.$1.start.compareTo(b.$1.start));

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Column(
        children: [
          // Subject as the title, type below: long names fit better.
          AppHeader(
            title: StepTitle(
              title: subject,
              subtitle: '${type.code} · ${type.label}',
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                screenSidePadding,
                20,
                screenSidePadding,
                24,
              ),
              children: [
                _SummaryCard(type: type, summary: summary),
                const SizedBox(height: 12),
                for (final (lecture, record) in rows)
                  _ClassRow(lecture: lecture, record: record),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// LV Laboratorijske vježbe / 24/32 75 % nastavna sata / bar.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.type, required this.summary});

  final LectureType type;
  final AttendanceSummary summary;

  @override
  Widget build(BuildContext context) {
    final color = type.labelColor;
    final percentColor = summary.isBelowThreshold
        ? attendanceWarningColor
        : color;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: type.background,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TypeBadge(type, background: Colors.white),
              const SizedBox(width: 8),
              Text(
                type.label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${summary.attendedHours}/${summary.countedHours}',
                style: TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                percentText(summary),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: percentColor,
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  teachingHoursWord(summary.countedHours),
                  style: const TextStyle(fontSize: 15, color: AppColors.text),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (summary.percent ?? 0) / 100,
              minHeight: 8,
              color: percentColor,
              backgroundColor: color.withValues(alpha: 0.2),
            ),
          ),
        ],
      ),
    );
  }
}

/// One class: status circle, "Pon, 26.10. · PI-LV1", time and room, and
/// "Prisutan · 4/4" on the right. [record] null = not marked yet.
class _ClassRow extends StatelessWidget {
  const _ClassRow({required this.lecture, required this.record});

  final Lecture lecture;
  final AttendanceRecord? record;

  @override
  Widget build(BuildContext context) {
    final record = this.record;
    final (color, label) = switch (record?.status) {
      null => (AppColors.textMuted, 'Nije označeno'),
      AttendanceStatus.nijeOdrzano => (AppColors.textMuted, 'Nije održano'),
      AttendanceStatus.odsutan => (
        attendanceWarningColor,
        'Odsutan · 0/${record!.totalHours}',
      ),
      final status => (
        _presentColor,
        '${status.label} · ${record!.attendedHours}/${record.totalHours}',
      ),
    };
    final start = lecture.start;
    final group = lecture.group;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => showLectureDetails(context, lecture),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                _StatusCircle(status: record?.status, color: color),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${shortDayNames[start.weekday - 1]}, '
                        '${start.day}.${start.month}.'
                        '${group == null ? '' : ' · $group'}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                      Text(
                        '${formatTime(start)}–${formatTime(lecture.end)}'
                        '${lecture.room.isEmpty ? '' : ' · ${lecture.room}'}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 32 px circle outlined in the status color with its symbol; partly there
/// is half filled (as on day cards); not marked is dashed with "?".
class _StatusCircle extends StatelessWidget {
  const _StatusCircle({required this.status, required this.color});

  final AttendanceStatus? status;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final symbol = switch (status) {
      null => Text(
        '?',
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
      AttendanceStatus.prisutan ||
      AttendanceStatus.djelomicno => Icon(Icons.check, size: 18, color: color),
      AttendanceStatus.odsutan => Icon(Icons.close, size: 18, color: color),
      AttendanceStatus.nijeOdrzano => Icon(
        Icons.remove,
        size: 18,
        color: color,
      ),
    };

    return SizedBox.square(
      dimension: 32,
      child: CustomPaint(
        // Not marked: a dashed outline instead of a solid one.
        painter: status == null ? _DashedCirclePainter(color) : null,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: const BoxDecoration(shape: BoxShape.circle),
          // The outline is painted on top, so the half fill can't cover it.
          foregroundDecoration: status == null
              ? null
              : BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 2),
                ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (status == AttendanceStatus.djelomicno)
                const Positioned.fill(
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: 0.5,
                    child: ColoredBox(color: _partlyFill),
                  ),
                ),
              symbol,
            ],
          ),
        ),
      ),
    );
  }
}

/// A dashed circle outline. Flutter's borders can't be dashed, so it's
/// drawn by hand: [_dashes] short arcs around the circle.
class _DashedCirclePainter extends CustomPainter {
  _DashedCirclePainter(this.color);

  static const _dashes = 10;

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final rect = Offset.zero & size;
    const step = 2 * pi / _dashes;
    for (var i = 0; i < _dashes; i++) {
      // Each dash covers 60 % of its step; the rest is the gap.
      canvas.drawArc(rect.deflate(1), i * step, step * 0.6, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedCirclePainter old) => old.color != color;
}
