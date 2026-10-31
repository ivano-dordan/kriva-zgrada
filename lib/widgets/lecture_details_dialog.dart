import 'package:flutter/material.dart';

import 'package:ferit_raspored/models/lecture.dart';
import 'package:ferit_raspored/theme/app_colors.dart';
import 'package:ferit_raspored/theme/lecture_type_colors.dart';
import 'package:ferit_raspored/utils/dates.dart';

/// Detalji termina – opens over the day view when a class card is tapped.
Future<void> showLectureDetails(BuildContext context, Lecture lecture) {
  return showDialog(
    context: context,
    barrierColor: const Color(0x8C0F1B33), // dark scrim
    builder: (context) => LectureDetailsDialog(lecture: lecture),
  );
}

class LectureDetailsDialog extends StatelessWidget {
  const LectureDetailsDialog({super.key, required this.lecture});

  final Lecture lecture;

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
            // A Stack is as big as its biggest child. The invisible copy
            // has every row (professor, "Termin u semestru"), so a class
            // with less info (e.g. Nepoznato) opens just as big, centered,
            // whatever font size the phone uses.
            child: Stack(
              alignment: Alignment.center,
              children: [
                Visibility.maintain(
                  visible: false,
                  child: _Details(lecture: _withEveryRow(lecture)),
                ),
                _Details(lecture: lecture),
              ],
            ),
          ),
          Positioned(
            top: 10,
            right: 10,
            child: Material(
              color: Colors.white.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(12),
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
        ],
      ),
    );
  }
}

/// [lecture] with all the optional info filled in (one-line subject).
Lecture _withEveryRow(Lecture lecture) => Lecture(
  subject: 'Predmet',
  type: lecture.type,
  start: lecture.start,
  end: lecture.end,
  room: lecture.room,
  professor: 'Nastavnik',
  group: lecture.group,
  occurrence: 1,
  totalOccurrences: 1,
  note: lecture.note, // a long note makes the dialog taller, as it should
);

class _Details extends StatelessWidget {
  const _Details({required this.lecture});

  final Lecture lecture;

  @override
  Widget build(BuildContext context) {
    final type = lecture.type;
    final accent = type.labelColor;

    return Column(
      mainAxisSize: MainAxisSize.min,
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
        if (lecture.professor.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            lecture.professor,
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
        if (lecture.totalOccurrences > 0) ...[
          const SizedBox(height: 20),
          const Text(
            'Termin u semestru',
            style: TextStyle(fontSize: 12, color: AppColors.text),
          ),
          const SizedBox(height: 4),
          Text(
            '${lecture.occurrence}/${lecture.totalOccurrences}',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              // FERIT sometimes shows e.g. 16/15, so stop at a full bar.
              value: (lecture.occurrence / lecture.totalOccurrences).clamp(
                0.0,
                1.0,
              ),
              minHeight: 8,
              color: accent,
              backgroundColor: accent.withValues(alpha: 0.2),
            ),
          ),
        ],
        if (lecture.note case final note?) ...[
          const SizedBox(height: 20),
          _NoteBox(note: note, color: accent),
        ],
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
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.sticky_note_2_outlined, size: 16, color: color),
              const SizedBox(width: 6),
              Text(
                'Napomena',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            // FERIT writes "kontrolna zadaća" in lowercase.
            note[0].toUpperCase() + note.substring(1),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, color: AppColors.text),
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
