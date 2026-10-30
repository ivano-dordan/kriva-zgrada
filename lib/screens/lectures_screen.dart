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
import 'package:ferit_raspored/widgets/error_message.dart';

/// Moji termini – the day view.
class LecturesScreen extends ConsumerWidget {
  const LecturesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = ref.watch(selectedDayProvider);
    final week = ref.watch(selectedWeekScheduleProvider);
    final myGroups = ref.watch(myGroupsProvider) ?? {};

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
                              lecture.isForGroups(myGroups),
                        )
                        .toList()
                      ..sort((a, b) => a.start.compareTo(b.start));

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                  children: [
                    _DayTitle(day: day, weekLabel: week.weekLabel),
                    const SizedBox(height: 16),
                    if (lectures.isEmpty)
                      const _EmptyDay()
                    else
                      _Timeline(lectures: lectures),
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

class _Header extends ConsumerWidget {
  const _Header();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final studyName = ref.watch(studyProvider)?.name ?? '';

    return Container(
      color: AppColors.navy,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
          child: Column(
            children: [
              Row(
                children: [
                  const _SmallLogo(),
                  const Spacer(),
                  // Program chip: tap -> change study.
                  Material(
                    color: AppColors.navyLight,
                    shape: const StadiumBorder(),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => const StudyScreen(),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            Text(
                              studyName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.expand_more,
                              size: 18,
                              color: AppColors.onNavyMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Temporary until Postavke (phase 6, step 4).
                  IconButton(
                    tooltip: 'Promijeni grupe',
                    icon: const Icon(Icons.tune, color: Colors.white),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const GroupsScreen(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Padding(
                padding: EdgeInsets.only(right: 8),
                child: _DayButtons(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SmallLogo extends StatelessWidget {
  const _SmallLogo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: AppColors.logoNavy,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.navyLight),
      ),
      child: const Icon(Icons.calendar_month, size: 20, color: Colors.white),
    );
  }
}

/// Pon–Sub of the selected week.
class _DayButtons extends ConsumerWidget {
  const _DayButtons();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final monday = ref.watch(selectedWeekProvider);
    final selected = ref.watch(selectedDayProvider);

    return Row(
      children: [
        for (var i = 0; i < 6; i++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: _DayButton(
                day: addDays(monday, i),
                isSelected: isSameDay(addDays(monday, i), selected),
                onTap: () => ref
                    .read(selectedDayProvider.notifier)
                    .select(addDays(monday, i)),
              ),
            ),
          ),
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
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: [
              Text(
                shortDayNames[day.weekday - 1],
                style: TextStyle(
                  fontSize: 12,
                  color: isSelected
                      ? AppColors.textMuted
                      : AppColors.onNavyMuted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${day.day}',
                style: TextStyle(
                  fontSize: 16,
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

  final DateTime day;
  final String? weekLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          formatLongDate(day),
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
          ),
        ),
        if (weekLabel case final label?)
          Text(label, style: const TextStyle(color: AppColors.textMuted)),
      ],
    );
  }
}

class _EmptyDay extends StatelessWidget {
  const _EmptyDay();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: 64),
      child: Column(
        children: [
          Icon(Icons.wb_sunny_outlined, size: 56, color: AppColors.textMuted),
          SizedBox(height: 16),
          Text(
            'Danas nema nastave',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.text,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Slobodan dan za tvoje grupe. Uživaj u pauzi.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

/// Vertical timeline from 08:00, 48 px per hour (0.8 px per minute).
class _Timeline extends StatelessWidget {
  const _Timeline({required this.lectures});

  static const _firstHour = 8;
  static const _pxPerMinute = 0.8;
  static const _labelWidth = 48.0;

  final List<Lecture> lectures;

  double _minutesSinceStart(DateTime time) =>
      ((time.hour - _firstHour) * 60 + time.minute).toDouble();

  @override
  Widget build(BuildContext context) {
    // Show hours up to the end of the last class (at least until 16:00).
    final lastEnd = lectures
        .map((l) => l.end.hour + 1)
        .reduce((a, b) => a > b ? a : b);
    final lastHour = lastEnd < 16 ? 16 : lastEnd;
    final hours = [for (var h = _firstHour; h <= lastHour; h++) h];

    return SizedBox(
      height: (lastHour - _firstHour) * 60 * _pxPerMinute + 16,
      child: Stack(
        children: [
          for (final hour in hours)
            Positioned(
              top: (hour - _firstHour) * 60 * _pxPerMinute,
              left: 0,
              right: 0,
              child: Row(
                children: [
                  SizedBox(
                    width: _labelWidth,
                    child: Text(
                      '${hour.toString().padLeft(2, '0')}:00',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  const Expanded(
                    child: Divider(height: 1, color: AppColors.borderLight),
                  ),
                ],
              ),
            ),
          for (final lecture in lectures)
            Positioned(
              top: _minutesSinceStart(lecture.start) * _pxPerMinute,
              height:
                  lecture.end.difference(lecture.start).inMinutes *
                  _pxPerMinute,
              left: _labelWidth,
              right: 0,
              child: _LectureCard(lecture: lecture),
            ),
        ],
      ),
    );
  }
}

class _LectureCard extends StatelessWidget {
  const _LectureCard({required this.lecture});

  final Lecture lecture;

  @override
  Widget build(BuildContext context) {
    final type = lecture.type;

    return Container(
      margin: const EdgeInsets.only(bottom: 2),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: type.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${formatTime(lecture.start)} – ${formatTime(lecture.end)} · '
            '${type.code}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: type.labelColor,
            ),
          ),
          const SizedBox(height: 2),
          // Flexible: in a short card the subject gives up space first,
          // so the time and room lines always stay visible.
          Flexible(
            child: Text(
              lecture.subject,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${lecture.group ?? '[nepoznata grupa]'} · ${lecture.room}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
