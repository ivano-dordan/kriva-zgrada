import 'package:flutter/material.dart';

import 'package:ferit_raspored/models/lecture.dart';
import 'package:ferit_raspored/theme/app_colors.dart';
import 'package:ferit_raspored/theme/lecture_type_colors.dart';
import 'package:ferit_raspored/utils/dates.dart';
import 'package:ferit_raspored/widgets/attendance_section.dart';

/// Detalji termina – opens over the day view when a class card is tapped.
///
/// [attendance]: false for a browsed study's class – no Prisutnost section.
Future<void> showLectureDetails(
  BuildContext context,
  Lecture lecture, {
  bool attendance = true,
}) {
  return showDialog(
    context: context,
    barrierColor: const Color(0x8C0F1B33), // dark scrim
    builder: (context) =>
        LectureDetailsDialog(lecture: lecture, attendance: attendance),
  );
}

class LectureDetailsDialog extends StatelessWidget {
  const LectureDetailsDialog({
    super.key,
    required this.lecture,
    this.attendance = true,
  });

  final Lecture lecture;
  final bool attendance;

  @override
  Widget build(BuildContext context) {
    final type = lecture.type;

    return Dialog(
      alignment: Alignment.topCenter,
      insetPadding: const EdgeInsets.fromLTRB(20, 80, 20, 24),
      backgroundColor: type.background,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Stack(
        children: [
          // Scrolls only if the screen is too short (small phone, big font).
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
            child: Column(
              children: [
                // A Stack is as big as its biggest child. The invisible
                // copy has every row (professor, "Termin u semestru"), so a
                // class with less info (e.g. Nepoznato) opens just as big,
                // whatever font size the phone uses. The real details fill
                // that space: info at the top, count or note at the bottom.
                Stack(
                  children: [
                    Visibility.maintain(
                      visible: false,
                      child: _Details(lecture: lecture, forSizing: true),
                    ),
                    Positioned.fill(child: _Details(lecture: lecture)),
                  ],
                ),
                // Below the equal-size part: adds its own height per state.
                if (attendance) AttendanceSection(lecture: lecture),
              ],
            ),
          ),
          Positioned(
            top: 10,
            right: 10,
            child: Material(
              color: Colors.white.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(12),
              // Tooltip: also what screen readers say for this button.
              child: Tooltip(
                message: 'Zatvori',
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => Navigator.of(context).pop(),
                  child: const SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(Icons.close, color: AppColors.navy),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The dialog's content. With [forSizing], every optional row is there
/// (invisible), to measure how big the dialog has to be.
class _Details extends StatelessWidget {
  const _Details({required this.lecture, this.forSizing = false});

  final Lecture lecture;
  final bool forSizing;

  @override
  Widget build(BuildContext context) {
    final type = lecture.type;
    final accent = type.labelColor;
    final professor = forSizing && lecture.professor.isEmpty
        ? 'Nastavnik'
        : lecture.professor;
    final hasCount = lecture.totalOccurrences > 0;
    final count = _CountBlock(
      occurrence: hasCount ? lecture.occurrence : 1,
      total: hasCount ? lecture.totalOccurrences : 1,
      color: accent,
    );
    final note = switch (lecture.note) {
      final note? => _NoteBox(note: note, color: accent),
      null => null,
    };

    // The bottom slot. Without a count, the note takes the count's place,
    // so the slot must fit whichever of the two is taller.
    final Widget bottom;
    if (forSizing && !hasCount) {
      bottom = Stack(children: [count, ?note]);
    } else {
      bottom = Column(
        children: [
          if (hasCount) count,
          if (hasCount && note != null) const SizedBox(height: 16),
          ?note,
        ],
      );
    }

    return Column(
      // The sizing copy is as tall as its rows; the real one fills it.
      mainAxisSize: forSizing ? MainAxisSize.min : MainAxisSize.max,
      children: [
        _TypeBadge(type: type),
        const SizedBox(height: 14),
        Text(
          lecture.subject,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 20,
            height: 1.25,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          '${formatTime(lecture.start)} – ${formatTime(lecture.end)}',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: accent,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          formatNumericDate(lecture.start),
          style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
        ),
        const SizedBox(height: 14),
        Text(
          lecture.room,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
          ),
        ),
        if (professor.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            professor,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
        ],
        const SizedBox(height: 10),
        Text(
          lecture.groupLabel,
          style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
        ),
        const SizedBox(height: 20),
        // Free space (if any) goes here, so the bottom slot sits at the
        // bottom, where the count is in every other dialog.
        if (!forSizing) const Spacer(),
        bottom,
      ],
    );
  }
}

/// "Termin u semestru 5/15" with a progress bar.
class _CountBlock extends StatelessWidget {
  const _CountBlock({
    required this.occurrence,
    required this.total,
    required this.color,
  });

  final int occurrence;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text(
          'Termin u semestru',
          style: TextStyle(fontSize: 12, color: AppColors.text),
        ),
        const SizedBox(height: 4),
        Text(
          '$occurrence/$total',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            // FERIT sometimes shows e.g. 16/15, so stop at a full bar.
            value: (occurrence / total).clamp(0.0, 1.0),
            minHeight: 8,
            color: color,
            backgroundColor: color.withValues(alpha: 0.2),
          ),
        ),
      ],
    );
  }
}

/// "Napomena" – FERIT's note, e.g. "kontrolna zadaća".
class _NoteBox extends StatelessWidget {
  const _NoteBox({required this.note, required this.color});

  final String note;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      // Compact: a one-line note fits where "Termin u semestru" would be.
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.sticky_note_2_outlined, size: 14, color: color),
              const SizedBox(width: 6),
              Text(
                'Napomena',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            // FERIT writes "kontrolna zadaća" in lowercase.
            note[0].toUpperCase() + note.substring(1),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: AppColors.text),
          ),
        ],
      ),
    );
  }
}

/// White pill: "LV · Laboratorijske vježbe", or just "Nepoznato".
class _TypeBadge extends StatelessWidget {
  const _TypeBadge({required this.type});

  final LectureType type;

  @override
  Widget build(BuildContext context) {
    final text = type == LectureType.unknown
        ? type.label
        : '${type.code} · ${type.label}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: type.labelColor,
        ),
      ),
    );
  }
}
