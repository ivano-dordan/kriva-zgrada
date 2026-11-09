import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ferit_raspored/models/attendance.dart';
import 'package:ferit_raspored/models/lecture.dart';
import 'package:ferit_raspored/providers/attendance_provider.dart';
import 'package:ferit_raspored/providers/schedule_provider.dart';
import 'package:ferit_raspored/providers/settings_provider.dart';
import 'package:ferit_raspored/theme/app_colors.dart';
import 'package:ferit_raspored/theme/lecture_type_colors.dart';
import 'package:ferit_raspored/utils/teaching_hours.dart';

const _presentColor = Color(0xFF0B5A3E);
const _partlyFill = Color(0xFFBFE6D1); // light green: hours attended
const _absentColor = Color(0xFFC9382E);
const _notHeldColor = Color(0xFF66738C);

/// "Prisutnost" at the bottom of Detalji: mark my class as Prisutan,
/// Odsutan or Nije održano, or how many hours I was there.
///
/// Nothing for other groups' classes; only a hint before the class starts.
class AttendanceSection extends ConsumerStatefulWidget {
  const AttendanceSection({super.key, required this.lecture});

  final Lecture lecture;

  @override
  ConsumerState<AttendanceSection> createState() => _AttendanceSectionState();
}

class _AttendanceSectionState extends ConsumerState<AttendanceSection> {
  // Local to this dialog, so plain setState is enough – no provider.
  bool _choosingHours = false;
  int _hours = 0;

  AttendanceNotifier get _notifier => ref.read(attendanceProvider.notifier);

  /// Tapping the selected button again removes the mark.
  void _tap(AttendanceStatus status, AttendanceRecord? mark) {
    if (mark?.status == status) {
      _notifier.unmark(widget.lecture);
    } else {
      _notifier.mark(widget.lecture, status);
    }
  }

  void _openStepper(AttendanceRecord mark) {
    setState(() {
      _choosingHours = true;
      // Already partly: start there. Prisutan (all hours): one less.
      _hours = mark.status == AttendanceStatus.djelomicno
          ? mark.attendedHours
          : mark.totalHours - 1;
    });
  }

  Future<void> _saveHours() async {
    await _notifier.mark(
      widget.lecture,
      AttendanceStatus.djelomicno,
      attendedHours: _hours,
    );
    if (mounted) setState(() => _choosingHours = false);
  }

  @override
  Widget build(BuildContext context) {
    final lecture = widget.lecture;
    final myGroups = ref.watch(myGroupsProvider) ?? {};
    // watch: redraw when any mark changes; then look up this class's one.
    ref.watch(attendanceProvider);
    final mark = _notifier.markOf(lecture);
    // My class – or one I marked before (e.g. of a group I've since left,
    // opened from the subject screen to fix it).
    if (!lecture.isForGroups(myGroups) && mark == null) {
      return const SizedBox.shrink();
    }

    if (ref.watch(clockProvider)().isBefore(lecture.start)) {
      return const Padding(
        padding: EdgeInsets.only(top: 20),
        child: Text(
          'Prisutnost možeš označiti kad termin počne.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: AppColors.textMuted),
        ),
      );
    }

    final accent = lecture.type.labelColor;
    final total = lecture.teachingHours;

    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.checklist, size: 18, color: accent),
              const SizedBox(width: 8),
              Text(
                'Prisutnost',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_choosingHours)
            _HoursStepper(
              hours: _hours,
              total: total,
              accent: accent,
              onChanged: (hours) => setState(() => _hours = hours),
              onSave: _saveHours,
            )
          else ...[
            _buttons(mark),
            // "Partly there" needs at least 2 hours (1 of 2) and starts
            // from a Prisutan mark (or adjusts a partial one).
            if (mark != null &&
                total > 1 &&
                (mark.status == AttendanceStatus.prisutan ||
                    mark.status == AttendanceStatus.djelomicno))
              TextButton(
                onPressed: () => _openStepper(mark),
                style: TextButton.styleFrom(foregroundColor: accent),
                child: Text(
                  mark.status == AttendanceStatus.djelomicno
                      ? 'Djelomično · ${mark.attendedHours} / '
                            '${teachingHoursLabel(mark.totalHours)}'
                      : 'Bio sam samo dio termina',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buttons(AttendanceRecord? mark) {
    final status = mark?.status;
    final partly = status == AttendanceStatus.djelomicno;
    return Row(
      children: [
        Expanded(
          child: _StatusButton(
            icon: Icons.check,
            label: AttendanceStatus.prisutan.label,
            color: _presentColor,
            isSelected: status == AttendanceStatus.prisutan,
            // Partly there: unselected look, filled light green from the
            // left as far as the hours go (2 / 4 = half).
            fill: partly ? mark!.attendedHours / mark.totalHours : 0,
            // From "partly", tapping Prisutan means "all of it".
            onTap: () => partly
                ? _notifier.mark(widget.lecture, AttendanceStatus.prisutan)
                : _tap(AttendanceStatus.prisutan, mark),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatusButton(
            icon: Icons.close,
            label: AttendanceStatus.odsutan.label,
            color: _absentColor,
            isSelected: status == AttendanceStatus.odsutan,
            onTap: () => _tap(AttendanceStatus.odsutan, mark),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatusButton(
            icon: Icons.remove,
            label: AttendanceStatus.nijeOdrzano.label,
            color: _notHeldColor,
            isSelected: status == AttendanceStatus.nijeOdrzano,
            onTap: () => _tap(AttendanceStatus.nijeOdrzano, mark),
          ),
        ),
      ],
    );
  }
}

/// White with a colored outline, or filled when selected. Icon above text.
class _StatusButton extends StatelessWidget {
  const _StatusButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.isSelected,
    required this.onTap,
    this.fill = 0,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  /// 0–1: how much of an unselected button is painted light green, from
  /// the left (partly there).
  final double fill;

  @override
  Widget build(BuildContext context) {
    final foreground = isSelected ? Colors.white : color;

    return Semantics(
      selected: isSelected || fill > 0,
      button: true,
      child: Material(
        color: isSelected ? color : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: color, width: 1.5),
        ),
        // Keeps the fill inside the rounded corners.
        clipBehavior: Clip.antiAlias,
        child: Stack(
          // Give the content the button's full width (a Stack normally
          // lets it shrink to its own size, which pushed it to the left).
          fit: StackFit.passthrough,
          children: [
            if (fill > 0)
              Positioned.fill(
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: fill,
                  // Ink (not a Container) paints on the Material, so the
                  // tap ripple still shows on top of it.
                  child: Ink(color: _partlyFill),
                ),
              ),
            _content(foreground),
          ],
        ),
      ),
    );
  }

  Widget _content(Color foreground) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 22, color: foreground),
              const SizedBox(height: 4),
              // Long words ("Nije održano") shrink instead of wrapping.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: foreground,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Koliko si bio na terminu?" – − 2 / 4 + and "Spremi".
class _HoursStepper extends StatelessWidget {
  const _HoursStepper({
    required this.hours,
    required this.total,
    required this.accent,
    required this.onChanged,
    required this.onSave,
  });

  final int hours;
  final int total;
  final Color accent;
  final ValueChanged<int> onChanged;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text(
          'Koliko si bio na terminu?',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _RoundButton(
              icon: Icons.remove,
              tooltip: 'Manje sati',
              color: accent,
              onTap: hours > 0 ? () => onChanged(hours - 1) : null,
            ),
            const SizedBox(width: 16),
            // Shrinks instead of overflowing with a large system font.
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  children: [
                    Text(
                      '$hours / $total',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                    Text(
                      teachingHoursWord(total),
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.text,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 16),
            _RoundButton(
              icon: Icons.add,
              tooltip: 'Više sati',
              color: accent,
              onTap: hours < total ? () => onChanged(hours + 1) : null,
            ),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton(
            onPressed: onSave,
            style: FilledButton.styleFrom(
              backgroundColor: _presentColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              textStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: const Text('Spremi'),
          ),
        ),
      ],
    );
  }
}

/// 52 px round − / + button; faded when it can't go further.
class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Opacity(
        opacity: onTap == null ? 0.4 : 1,
        child: Material(
          color: Colors.white.withValues(alpha: 0.6),
          shape: CircleBorder(side: BorderSide(color: color, width: 1.5)),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox.square(
              dimension: 52,
              child: Icon(icon, color: color),
            ),
          ),
        ),
      ),
    );
  }
}
