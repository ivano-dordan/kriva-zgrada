import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ferit_raspored/models/attendance.dart';
import 'package:ferit_raspored/models/lecture.dart';
import 'package:ferit_raspored/providers/attendance_provider.dart';
import 'package:ferit_raspored/providers/schedule_provider.dart';
import 'package:ferit_raspored/providers/settings_provider.dart';
import 'package:ferit_raspored/theme/app_colors.dart';
import 'package:ferit_raspored/theme/lecture_type_colors.dart';
import 'package:ferit_raspored/utils/dates.dart';
import 'package:ferit_raspored/utils/timeline_layout.dart';
import 'package:ferit_raspored/widgets/app_header.dart';
import 'package:ferit_raspored/widgets/error_message.dart';
import 'package:ferit_raspored/widgets/lecture_details_dialog.dart';

/// The day view: Moji termini, or Svi termini with the switch in the header.
class LecturesScreen extends ConsumerWidget {
  const LecturesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = ref.watch(selectedDayProvider);
    final monday = ref.watch(selectedWeekProvider);
    // Watched directly (not through selectedWeekScheduleProvider): when it's
    // refreshed, .when() keeps showing the old week until the new one is in,
    // instead of a spinner.
    // Browsing another study: its week, and always all of its classes.
    final browsing = ref.watch(browseStudyProvider);
    final week = ref.watch(shownWeekProvider(browsing, monday));
    final myGroups = ref.watch(myGroupsProvider) ?? {};
    final showAll = browsing != null || ref.watch(showAllProvider);
    final seen = ref.watch(seenLecturesProvider);
    final study = ref.watch(studyProvider);
    final attendance = ref.watch(attendanceProvider);
    final groupAddedDates = ref.watch(groupAddedDatesProvider);
    final now = ref.watch(clockProvider)();

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Column(
        children: [
          const _Header(),
          if (browsing != null) _BrowseBanner(name: browsing.name),
          Expanded(
            child: _SwipeDays(
              day: day,
              child: week.when(
                // After an error, "Pokušaj ponovno" should show the spinner.
                skipLoadingOnRefresh: !week.hasError,
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) => ErrorMessage(
                  onRetry: () => ref.invalidate(scheduleProvider),
                ),
                data: (week) {
                  final lectures =
                      week.lectures
                          .where(
                            (lecture) =>
                                isSameDay(lecture.start, day) &&
                                _isShown(lecture, myGroups, showAll),
                          )
                          .toList()
                        ..sort((a, b) => a.start.compareTo(b.start));

                  // Pull down to download this week again right now.
                  return RefreshIndicator(
                    onRefresh: () => refreshWeek(ref, monday),
                    child: ListView(
                      // Pullable even when the day is short (or empty).
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        screenSidePadding,
                        20,
                        screenSidePadding,
                        bottomNavSpace(context),
                      ),
                      children: [
                        _DayTitle(day: day, weekLabel: week.weekLabel),
                        if (week.isOffline) _OfflineNote(savedAt: week.savedAt),
                        const SizedBox(height: 12),
                        if (lectures.isEmpty)
                          _EmptyDay(showAll: showAll)
                        else
                          _Timeline(
                            lectures: lectures,
                            // The "mine" icon only makes sense when others are
                            // shown too.
                            isMine: (lecture) =>
                                browsing == null &&
                                showAll &&
                                lecture.isForGroups(myGroups),
                            // New/changed since the last download, or a
                            // makeup class – until it's tapped once.
                            isNew: (lecture) =>
                                browsing == null &&
                                (week.newIds.contains(lecture.id) ||
                                    lecture.isMakeup) &&
                                !seen.contains(lecture.id),
                            onOpen: (lecture) => ref
                                .read(seenLecturesProvider.notifier)
                                .markSeen(lecture.id),
                            // Not for a browsed study's classes.
                            attendance: browsing == null,
                            // Attendance marks: only in Moji termini.
                            markOf: (lecture) => showAll || study == null
                                ? null
                                : cardMarkFor(
                                    lecture: lecture,
                                    record:
                                        attendance[AttendanceRecord.keyOf(
                                          study.code,
                                          lecture,
                                        )],
                                    groupAddedDates: groupAddedDates,
                                    now: now,
                                  ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final browsing = ref.watch(browseStudyProvider) != null;
    return AppHeader(
      title: const ProgramChip(),
      // Browsing: always all classes, so a title instead of the switch.
      below: [
        browsing ? const _AllClassesTitle() : const _ModeSwitch(),
        const _DayButtons(),
      ],
    );
  }
}

/// "Svi termini" in place of the Moji/Svi switch while browsing.
class _AllClassesTitle extends StatelessWidget {
  const _AllClassesTitle();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 6),
      child: Text(
        'Svi termini',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}

/// Thin blue line under the header: "Pregledavaš: RI 2. godina". The way
/// back is the round button at the bottom left.
class _BrowseBanner extends StatelessWidget {
  const _BrowseBanner({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primary,
      padding: const EdgeInsets.symmetric(
        horizontal: screenSidePadding,
        vertical: 8,
      ),
      child: Row(
        children: [
          const Icon(Icons.visibility_outlined, size: 20, color: Colors.white),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Pregledavaš: $name',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeSwitch extends ConsumerWidget {
  const _ModeSwitch();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showAll = ref.watch(showAllProvider);
    final notifier = ref.read(showAllProvider.notifier);

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.navyLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _ModeButton(
            label: 'Moji termini',
            isSelected: !showAll,
            onTap: () => notifier.set(false),
          ),
          _ModeButton(
            label: 'Svi termini',
            isSelected: showAll,
            onTap: () => notifier.set(true),
          ),
        ],
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: isSelected ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          borderRadius: BorderRadius.circular(9),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: isSelected ? AppColors.navy : Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Swipe left/right for the next/previous day (across weeks too).
class _SwipeDays extends ConsumerWidget {
  const _SwipeDays({required this.day, required this.child});

  final DateTime day;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onHorizontalDragEnd: (details) {
        final notifier = ref.read(selectedDayProvider.notifier);
        // Finger moving left -> next day, like turning a page.
        switch (_swipeDirection(details)) {
          case 1:
            notifier.nextDay();
          case -1:
            notifier.previousDay();
        }
      },
      child: _SlideOnChange(
        date: day,
        distance: 0.25,
        fade: true,
        child: child,
      ),
    );
  }
}

/// 1 = swiped left (go forward), -1 = swiped right (go back), 0 = too slow
/// to count as a swipe (a wobble while scrolling).
int _swipeDirection(DragEndDetails details) {
  const minSpeed = 300.0; // px per second
  final speed = details.primaryVelocity ?? 0;
  if (speed < -minSpeed) return 1;
  if (speed > minSpeed) return -1;
  return 0;
}

/// Animates [child] whenever [date] changes: the new one slides in from the
/// side it comes from (a later date from the right), the old one slides out
/// the other way. [distance] is in widths: 1 = all the way off screen.
class _SlideOnChange extends StatefulWidget {
  const _SlideOnChange({
    required this.date,
    required this.distance,
    this.fade = false,
    required this.child,
  });

  final DateTime date;
  final double distance;
  final bool fade;
  final Widget child;

  @override
  State<_SlideOnChange> createState() => _SlideOnChangeState();
}

class _SlideOnChangeState extends State<_SlideOnChange> {
  bool _forward = true; // new date is later -> comes in from the right

  @override
  void didUpdateWidget(_SlideOnChange oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Called when the parent rebuilds with a new date, before build().
    if (!isSameDay(widget.date, oldWidget.date)) {
      _forward = widget.date.isAfter(oldWidget.date);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = ValueKey(widget.date);

    // AnimatedSwitcher animates between its old and new child whenever the
    // child's key changes – here, the date.
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) {
        // The new child comes in from one side, the old one leaves to the
        // other. (The old one's animation runs backwards, 1 -> 0.)
        final isNew = child.key == current;
        final from = isNew == _forward ? widget.distance : -widget.distance;
        final slide = SlideTransition(
          position: Tween(
            begin: Offset(from, 0),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        );
        return widget.fade
            ? FadeTransition(opacity: animation, child: slide)
            : slide;
      },
      child: KeyedSubtree(key: current, child: widget.child),
    );
  }
}

/// Moji termini: only my groups' classes. Svi termini: every class.
bool _isShown(Lecture lecture, Set<String> myGroups, bool showAll) =>
    showAll || lecture.isForGroups(myGroups);

/// Pon–Sub of the selected week.
class _DayButtons extends ConsumerWidget {
  const _DayButtons();

  static const _gap = 8.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final monday = ref.watch(selectedWeekProvider);
    final selected = ref.watch(selectedDayProvider);
    final myGroups = ref.watch(myGroupsProvider) ?? {};
    final browsing = ref.watch(browseStudyProvider);
    final showAll = browsing != null || ref.watch(showAllProvider);
    // Days with a kolokvij among the classes shown, so a yellow day button
    // always means a yellow card on that day. Empty while still loading.
    final examDays = {
      for (final lecture
          in ref.watch(shownWeekProvider(browsing, monday)).value?.lectures ??
              <Lecture>[])
        if (lecture.isRevisionExam && _isShown(lecture, myGroups, showAll))
          lecture.start.weekday,
    };

    // Swiping the day buttons changes the week (same weekday).
    return GestureDetector(
      onHorizontalDragEnd: (details) {
        final weeks = _swipeDirection(details);
        if (weeks != 0) {
          ref.read(selectedDayProvider.notifier).moveWeeks(weeks);
        }
      },
      // A new week: the old row slides off screen, the new one slides in.
      child: _SlideOnChange(
        date: monday,
        distance: 1,
        child: Row(
          children: [
            for (var i = 0; i < 6; i++) ...[
              if (i > 0) const SizedBox(width: _gap),
              Expanded(
                child: _DayButton(
                  day: addDays(monday, i),
                  isSelected: isSameDay(addDays(monday, i), selected),
                  hasExam: examDays.contains(addDays(monday, i).weekday),
                  onTap: () => ref
                      .read(selectedDayProvider.notifier)
                      .select(addDays(monday, i)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DayButton extends StatelessWidget {
  const _DayButton({
    required this.day,
    required this.isSelected,
    required this.hasExam,
    required this.onTap,
  });

  final DateTime day;
  final bool isSelected;
  final bool hasExam; // yellow border
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = isSelected ? AppColors.navy : Colors.white;

    return Material(
      color: isSelected ? Colors.white : AppColors.navyLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: hasExam
            ? const BorderSide(color: AppColors.accentYellow, width: 2)
            : BorderSide.none,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Column(
            children: [
              Text(
                shortDayNames[day.weekday - 1],
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: foreground,
                ),
              ),
              Text(
                '${day.day}',
                style: TextStyle(
                  fontSize: 18,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayTitle extends StatelessWidget {
  const _DayTitle({required this.day, required this.weekLabel});

  static const _style = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    color: AppColors.textMuted,
  );

  final DateTime day;
  final String? weekLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Expanded: a long date takes the free space, the week label
        // stays on the right.
        Expanded(child: Text(formatLongDate(day), style: _style)),
        if (weekLabel case final label?) Text(label, style: _style),
      ],
    );
  }
}

/// "Bez interneta · spremljeno 31.10. u 14:20" – shown when the download
/// failed and this is the copy saved on the phone.
class _OfflineNote extends StatelessWidget {
  const _OfflineNote({required this.savedAt});

  final DateTime? savedAt;

  @override
  Widget build(BuildContext context) {
    final time = savedAt;
    final text = time == null
        ? 'Bez interneta · prikazan spremljeni raspored'
        : 'Bez interneta · spremljeno ${time.day}.${time.month}. '
              'u ${formatTime(time)}';

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 16,
            color: AppColors.textMuted,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyDay extends StatelessWidget {
  const _EmptyDay({required this.showAll});

  final bool showAll;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 140, 32, 0),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: AppColors.primarySoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.wb_sunny_outlined,
              size: 32,
              color: Color(0xFF1A45B8),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Danas nema nastave',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            showAll
                ? 'Ovaj dan nema nastave ni za jednu grupu.'
                : 'Slobodan dan za tvoje grupe. Uživaj u pauzi.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              height: 1.45,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Vertical timeline from 08:00, 48 px per hour (0.8 px per minute).
class _Timeline extends StatelessWidget {
  const _Timeline({
    required this.lectures,
    required this.isMine,
    required this.isNew,
    required this.onOpen,
    required this.markOf,
    required this.attendance,
  });

  static const _firstHour = 8;
  static const _minLastHour = 16;
  static const _pxPerMinute = 0.8;
  static const _labelWidth = 46.0; // cards start after the hour labels
  static const _topInset = 8.0; // room for the first label above its line
  static const _columnGap = 8.0;

  final List<Lecture> lectures;
  final bool Function(Lecture lecture) isMine;
  final bool Function(Lecture lecture) isNew;
  final void Function(Lecture lecture) onOpen;
  final CardMark? Function(Lecture lecture) markOf;
  final bool attendance; // Prisutnost in Detalji

  /// Y of a time on the timeline.
  double _y(DateTime time) =>
      _topInset + ((time.hour - _firstHour) * 60 + time.minute) * _pxPerMinute;

  @override
  Widget build(BuildContext context) {
    // Show the whole day: at least until 16:00, and always one full hour
    // past the end of the last class.
    final lastEnd = lectures
        .map((l) => l.end.hour + 1)
        .reduce((a, b) => a > b ? a : b);
    final lastHour = lastEnd < _minLastHour ? _minLastHour : lastEnd;
    final hours = [for (var h = _firstHour; h <= lastHour; h++) h];

    return SizedBox(
      height: _y(DateTime(0, 1, 1, lastHour)) + 8,
      // LayoutBuilder tells us the available width, so overlapping
      // classes can each get an equal share of it.
      child: LayoutBuilder(
        builder: (context, constraints) => Stack(
          children: [
            for (final hour in hours)
              Positioned(
                // The label is 16 px tall and centered on its line.
                top: _y(DateTime(0, 1, 1, hour)) - 8,
                left: 0,
                right: 0,
                height: 16,
                child: Row(
                  children: [
                    Text(
                      '${hour.toString().padLeft(2, '0')}:00',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Divider(height: 1, color: AppColors.borderLight),
                    ),
                  ],
                ),
              ),
            for (final placed in layoutColumns(lectures))
              _positioned(placed, constraints.maxWidth - _labelWidth),
          ],
        ),
      ),
    );
  }

  Widget _positioned(PlacedLecture placed, double cardsWidth) {
    final lecture = placed.lecture;
    final columnWidth = cardsWidth / placed.columnCount;

    return Positioned(
      top: _y(lecture.start),
      height: lecture.end.difference(lecture.start).inMinutes * _pxPerMinute,
      left: _labelWidth + placed.column * columnWidth,
      // The gap separates side-by-side cards; the last column needs none.
      width: placed.column == placed.columnCount - 1
          ? columnWidth
          : columnWidth - _columnGap,
      child: _LectureCard(
        lecture: lecture,
        isMine: isMine(lecture),
        isNew: isNew(lecture),
        onOpen: () => onOpen(lecture),
        mark: markOf(lecture),
        attendance: attendance,
      ),
    );
  }
}

class _LectureCard extends StatelessWidget {
  const _LectureCard({
    required this.lecture,
    required this.isMine,
    required this.isNew,
    required this.onOpen,
    required this.mark,
    required this.attendance,
  });

  final Lecture lecture;
  final bool isMine; // people icon in Svi termini
  final bool isNew; // blue dot before the time
  final VoidCallback onOpen; // tapped: the dot goes away
  final CardMark? mark; // attendance circle in Moji termini
  final bool attendance; // Prisutnost in Detalji (not while browsing)

  // Card heights (px) below which a smaller layout is used: a card is
  // "minutes × 0.8" tall, so 30 min is only 24 px.
  static const _fullHeight = 68.0; // time, subject, group · room
  static const _twoLineHeight = 46.0; // time, subject

  @override
  Widget build(BuildContext context) {
    final type = lecture.type;

    return GestureDetector(
      onTap: () {
        onOpen();
        showLectureDetails(context, lecture, attendance: attendance);
      },
      // The card picks a layout from its own height: a short class shows
      // at least its name.
      child: LayoutBuilder(
        builder: (context, constraints) {
          final height = constraints.maxHeight;
          final compact = height < _twoLineHeight;
          final markSize = compact ? 16.0 : 22.0;

          return Stack(
            children: [
              Container(
                height: height,
                margin: const EdgeInsets.only(bottom: 2),
                padding: compact
                    ? const EdgeInsets.symmetric(horizontal: 8)
                    : const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: type.background,
                  borderRadius: BorderRadius.circular(compact ? 8 : 12),
                ),
                // Painted on top of the card, so the border doesn't push the
                // text inwards like a normal border would.
                foregroundDecoration: lecture.isRevisionExam
                    ? BoxDecoration(
                        borderRadius: BorderRadius.circular(compact ? 8 : 12),
                        border: Border.all(
                          color: AppColors.accentYellow,
                          width: 2,
                        ),
                      )
                    : null,
                child: compact
                    ? _oneLine(type, markSize)
                    : _lines(type, withGroup: height >= _fullHeight),
              ),
              if (mark case final mark?)
                Positioned(
                  // Centered on a short card, in the corner on a normal one.
                  top: compact ? (height - 2 - markSize) / 2 : 6,
                  right: compact ? 4 : 6,
                  child: _MarkCircle(mark, size: markSize),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _newDot() => Semantics(
    label: 'Novo',
    child: Container(
      width: 7,
      height: 7,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
      ),
    ),
  );

  String get _time => '${formatTime(lecture.start)}–${formatTime(lecture.end)}';

  /// Short class: "Subject  08:00–08:30" on one line. The name comes first,
  /// so if anything is cut ("…"), it's the time.
  Widget _oneLine(LectureType type, double markSize) {
    return Row(
      children: [
        if (isNew) ...[_newDot(), const SizedBox(width: 5)],
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: lecture.subject,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                TextSpan(
                  text: '  $_time',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: type.labelColor,
                  ),
                ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (isMine)
          Icon(
            Icons.people_outline,
            size: 14,
            color: type.labelColor,
            semanticLabel: 'Moj termin',
          ),
        if (mark != null) SizedBox(width: markSize),
      ],
    );
  }

  /// Normal card: time row, subject, and (if tall enough) group · room.
  Widget _lines(LectureType type, {required bool withGroup}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            // Takes all the free width, so the people icon after it always
            // sits at the right end. Inside, the time shrinks (…) on a
            // narrow card and the pen stays right after it.
            Expanded(
              child: Row(
                children: [
                  if (isNew) ...[_newDot(), const SizedBox(width: 5)],
                  Flexible(
                    child: Text(
                      _time,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: type.labelColor,
                      ),
                    ),
                  ),
                  if (lecture.isRevisionExam) ...[
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.edit_outlined,
                      size: 14,
                      color: AppColors.accentYellow,
                      semanticLabel: 'Kolokvij',
                    ),
                  ],
                ],
              ),
            ),
            // Same icon as "Moje grupe" in Postavke.
            if (isMine)
              Icon(
                Icons.people_outline,
                size: 16,
                color: type.labelColor,
                semanticLabel: 'Moj termin',
              ),
            // Room for the mark circle drawn on top.
            if (mark != null) const SizedBox(width: 22),
          ],
        ),
        Flexible(
          child: Text(
            lecture.subject,
            maxLines: withGroup ? 2 : 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15,
              height: 1.3,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
        ),
        if (withGroup)
          Text(
            '${lecture.groupLabel} · ${lecture.room}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
      ],
    );
  }
}

/// 22 px white circle at a card's top right: ✓ prisutan, half-filled ✓
/// djelomično, ✗ odsutan, – nije održano, ? not marked yet.
class _MarkCircle extends StatelessWidget {
  const _MarkCircle(this.mark, {this.size = 22});

  static const _present = Color(0xFF0B5A3E);
  static const _absent = Color(0xFFB3261E);
  static const _partlyFill = Color(0xFFBFE6D1); // as in Detalji

  final CardMark mark;
  final double size; // 22, or 16 on a short card

  @override
  Widget build(BuildContext context) {
    final iconSize = size * 0.55; // 12 px in the normal 22 px circle
    final Widget symbol = switch (mark) {
      CardMark.prisutan ||
      CardMark.djelomicno => Icon(Icons.check, size: iconSize, color: _present),
      CardMark.odsutan => Icon(Icons.close, size: iconSize, color: _absent),
      CardMark.nijeOdrzano => Icon(
        Icons.remove,
        size: iconSize,
        color: AppColors.textMuted,
      ),
      CardMark.unmarked => Text(
        '?',
        style: TextStyle(
          fontSize: iconSize,
          height: 1,
          fontWeight: FontWeight.w800,
          color: AppColors.textMuted,
        ),
      ),
    };

    return Semantics(
      label: mark.label,
      child: ExcludeSemantics(
        child: Container(
          width: size,
          height: size,
          // Keeps the half fill inside the circle.
          clipBehavior: Clip.antiAlias,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          // The outline is painted on top, so the half fill can't cover it.
          foregroundDecoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Partly there: always the left half, not by hours.
              if (mark == CardMark.djelomicno)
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
