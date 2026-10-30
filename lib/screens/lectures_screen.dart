import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ferit_raspored/models/lecture.dart';
import 'package:ferit_raspored/providers/schedule_provider.dart';
import 'package:ferit_raspored/providers/settings_provider.dart';
import 'package:ferit_raspored/screens/groups_screen.dart';
import 'package:ferit_raspored/screens/study_screen.dart';
import 'package:ferit_raspored/theme/app_colors.dart';
import 'package:ferit_raspored/theme/lecture_type_colors.dart';
import 'package:ferit_raspored/utils/dates.dart';
import 'package:ferit_raspored/utils/timeline_layout.dart';
import 'package:ferit_raspored/widgets/app_logo.dart';
import 'package:ferit_raspored/widgets/error_message.dart';
import 'package:ferit_raspored/widgets/lecture_details_dialog.dart';

// Side padding used by the header and the body (design: 20 px).
const _sidePadding = 20.0;

/// The day view: Moji termini, or Svi termini with the switch in the header.
class LecturesScreen extends ConsumerWidget {
  const LecturesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = ref.watch(selectedDayProvider);
    final week = ref.watch(selectedWeekScheduleProvider);
    final myGroups = ref.watch(myGroupsProvider) ?? {};
    final showAll = ref.watch(showAllProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Column(
        children: [
          const _Header(),
          Expanded(
            child: week.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) =>
                  ErrorMessage(onRetry: () => ref.invalidate(scheduleProvider)),
              data: (week) {
                final lectures =
                    week.lectures
                        .where(
                          (lecture) =>
                              isSameDay(lecture.start, day) &&
                              (showAll || lecture.isForGroups(myGroups)),
                        )
                        .toList()
                      ..sort((a, b) => a.start.compareTo(b.start));

                return ListView(
                  padding: const EdgeInsets.fromLTRB(
                    _sidePadding,
                    20,
                    _sidePadding,
                    32,
                  ),
                  children: [
                    _DayTitle(day: day, weekLabel: week.weekLabel),
                    const SizedBox(height: 12),
                    if (lectures.isEmpty)
                      _EmptyDay(showAll: showAll)
                    else
                      _Timeline(
                        lectures: lectures,
                        // Outline only makes sense when others are shown too.
                        isMine: (lecture) =>
                            showAll && lecture.isForGroups(myGroups),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.navy,
      child: const SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(_sidePadding, 12, _sidePadding, 16),
          child: Column(
            children: [
              Row(
                children: [
                  _HeaderLogo(),
                  SizedBox(width: 12),
                  Expanded(child: _ProgramChip()),
                ],
              ),
              SizedBox(height: 12),
              _ModeSwitch(),
              SizedBox(height: 12),
              _DayButtons(),
            ],
          ),
        ),
      ),
    );
  }
}

/// 46 px logo with a thin light border, as in the design.
class _HeaderLogo extends StatelessWidget {
  const _HeaderLogo();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white24),
      ),
      child: const AppLogo(size: 46),
    );
  }
}

/// Two-line chip with the chosen study. Tap -> change study.
class _ProgramChip extends ConsumerWidget {
  const _ProgramChip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final study = ref.watch(studyProvider);

    return Material(
      color: AppColors.navyLight,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (context) => const StudyScreen())),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      study?.name ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    if (study?.subtitle case final subtitle?)
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.onNavyMuted,
                        ),
                      ),
                  ],
                ),
              ),
              // Temporary until Postavke (phase 6, step 4).
              IconButton(
                tooltip: 'Promijeni grupe',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.tune, color: AppColors.onNavyMuted),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const GroupsScreen()),
                ),
              ),
              const Icon(Icons.expand_more, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}

/// Segmented control: Moji termini / Svi termini.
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

/// Pon–Sub of the selected week.
class _DayButtons extends ConsumerWidget {
  const _DayButtons();

  static const _gap = 8.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final monday = ref.watch(selectedWeekProvider);
    final selected = ref.watch(selectedDayProvider);

    return Row(
      children: [
        for (var i = 0; i < 6; i++) ...[
          if (i > 0) const SizedBox(width: _gap),
          Expanded(
            child: _DayButton(
              day: addDays(monday, i),
              isSelected: isSameDay(addDays(monday, i), selected),
              onTap: () => ref
                  .read(selectedDayProvider.notifier)
                  .select(addDays(monday, i)),
            ),
          ),
        ],
      ],
    );
  }
}

class _DayButton extends StatelessWidget {
  const _DayButton({
    required this.day,
    required this.isSelected,
    required this.onTap,
  });

  final DateTime day;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = isSelected ? AppColors.navy : Colors.white;

    return Material(
      color: isSelected ? Colors.white : AppColors.navyLight,
      borderRadius: BorderRadius.circular(12),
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
  const _Timeline({required this.lectures, required this.isMine});

  static const _firstHour = 8;
  static const _minLastHour = 16;
  static const _pxPerMinute = 0.8;
  static const _labelWidth = 46.0; // cards start after the hour labels
  static const _topInset = 8.0; // room for the first label above its line
  static const _columnGap = 8.0;

  final List<Lecture> lectures;
  final bool Function(Lecture lecture) isMine;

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
      child: _LectureCard(lecture: lecture, isMine: isMine(lecture)),
    );
  }
}

class _LectureCard extends StatelessWidget {
  const _LectureCard({required this.lecture, required this.isMine});

  final Lecture lecture;
  final bool isMine; // navy outline in Svi termini

  @override
  Widget build(BuildContext context) {
    final type = lecture.type;

    return GestureDetector(
      onTap: () => showLectureDetails(context, lecture),
      child: Container(
        margin: const EdgeInsets.only(bottom: 2),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: type.background,
          borderRadius: BorderRadius.circular(12),
          // Flutter draws the border inside the box, like CSS "inset".
          border: isMine ? Border.all(color: AppColors.navy) : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${formatTime(lecture.start)}–${formatTime(lecture.end)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: type.labelColor,
              ),
            ),
            // Flexible: in a short card the subject gives up space first,
            // so the time and room lines always stay visible.
            Flexible(
              child: Text(
                lecture.subject,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.3,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
            ),
            Text(
              '${lecture.group ?? '[nepoznata grupa]'} · ${lecture.room}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
