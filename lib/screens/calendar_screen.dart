import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ferit_raspored/providers/home_tab_provider.dart';
import 'package:ferit_raspored/providers/schedule_provider.dart';
import 'package:ferit_raspored/theme/app_colors.dart';
import 'package:ferit_raspored/utils/dates.dart';
import 'package:ferit_raspored/widgets/app_header.dart';

/// Zimski (October–February) or ljetni semester for [day].
String _semesterName(DateTime day) =>
    day.month >= 10 || day.month <= 2 ? 'Zimski semestar' : 'Ljetni semestar';

/// Kalendar – pick a day in a month grid, then show its week in Dan.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  // Picked here but not shown in Dan until "Prikaži tjedan", so browsing
  // the calendar never downloads anything.
  late DateTime _selected = ref.read(selectedDayProvider);
  late DateTime _month = DateTime(_selected.year, _selected.month);

  void _select(DateTime day) {
    setState(() {
      _selected = day;
      _month = DateTime(day.year, day.month);
    });
  }

  void _changeMonth(int delta) {
    setState(() => _month = DateTime(_month.year, _month.month + delta));
  }

  void _showWeek() {
    ref.read(selectedDayProvider.notifier).select(_selected);
    ref.read(homeTabProvider.notifier).select(HomeTab.day);
  }

  @override
  Widget build(BuildContext context) {
    // When the day changes in Dan (day buttons), follow it here too.
    ref.listen(selectedDayProvider, (previous, next) => _select(next));

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Column(
        children: [
          const AppHeader(title: ProgramChip()),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                screenSidePadding,
                12,
                screenSidePadding,
                16,
              ),
              children: [
                _MonthTitle(
                  month: _month,
                  onPrevious: () => _changeMonth(-1),
                  onNext: () => _changeMonth(1),
                ),
                const SizedBox(height: 8),
                _MonthGrid(
                  month: _month,
                  selected: _selected,
                  onSelect: _select,
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              screenSidePadding,
              8,
              screenSidePadding,
              bottomNavSpace(context) + 4,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _semesterName(_selected),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 56,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: _showWeek,
                    child: Text(
                      'Prikaži tjedan ${formatWeekRange(mondayOf(_selected))}',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Listopad 2026." with ‹ › to change month.
class _MonthTitle extends StatelessWidget {
  const _MonthTitle({
    required this.month,
    required this.onPrevious,
    required this.onNext,
  });

  final DateTime month;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            formatMonthYear(month),
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Prethodni mjesec',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.chevron_left, color: AppColors.textMuted),
          onPressed: onPrevious,
        ),
        IconButton(
          tooltip: 'Sljedeći mjesec',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.chevron_right, color: AppColors.textMuted),
          onPressed: onNext,
        ),
      ],
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.selected,
    required this.onSelect,
  });

  static const _gap = 5.0;

  final DateTime month; // first day of the shown month
  final DateTime selected;
  final void Function(DateTime day) onSelect;

  @override
  Widget build(BuildContext context) {
    // The grid starts on the Monday on or before the 1st and has as many
    // full weeks as the month needs (4–6).
    final firstCell = mondayOf(month);
    final weeks = ((month.weekday - 1 + daysInMonth(month)) / 7).ceil();
    final selectedMonday = mondayOf(selected);

    return Column(
      children: [
        Row(
          children: [
            for (final name in shortDayNames)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ),
          ],
        ),
        for (var week = 0; week < weeks; week++)
          Padding(
            padding: const EdgeInsets.only(bottom: _gap),
            child: Row(
              children: [
                for (var weekday = 0; weekday < 7; weekday++) ...[
                  if (weekday > 0) const SizedBox(width: _gap),
                  Expanded(
                    child: _DayCell(
                      day: addDays(firstCell, week * 7 + weekday),
                      inMonth:
                          addDays(firstCell, week * 7 + weekday).month ==
                          month.month,
                      isSelected: isSameDay(
                        addDays(firstCell, week * 7 + weekday),
                        selected,
                      ),
                      // Mon–Sat of the selected week; Sunday has no classes.
                      inSelectedWeek:
                          weekday < 6 &&
                          isSameDay(
                            addDays(firstCell, week * 7),
                            selectedMonday,
                          ),
                      onTap: () =>
                          onSelect(addDays(firstCell, week * 7 + weekday)),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.inMonth,
    required this.isSelected,
    required this.inSelectedWeek,
    required this.onTap,
  });

  final DateTime day;
  final bool inMonth;
  final bool isSelected;
  final bool inSelectedWeek;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color background;
    if (isSelected) {
      background = AppColors.primary;
    } else if (inSelectedWeek) {
      background = AppColors.weekHighlight;
    } else if (inMonth) {
      background = Colors.white;
    } else {
      background = Colors.transparent; // days of the previous/next month
    }

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: SizedBox(
          height: 44,
          child: Center(
            child: Text(
              '${day.day}',
              style: TextStyle(
                fontSize: 17,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                color: isSelected
                    ? Colors.white
                    : inMonth
                    ? AppColors.text
                    : AppColors.textMuted.withValues(alpha: 0.7),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
