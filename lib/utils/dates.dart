const shortDayNames = ['Pon', 'Uto', 'Sri', 'Čet', 'Pet', 'Sub', 'Ned'];

const _dayNames = [
  'Ponedjeljak',
  'Utorak',
  'Srijeda',
  'Četvrtak',
  'Petak',
  'Subota',
  'Nedjelja',
];

// Genitive, as in "22. listopada".
const _monthNames = [
  'siječnja',
  'veljače',
  'ožujka',
  'travnja',
  'svibnja',
  'lipnja',
  'srpnja',
  'kolovoza',
  'rujna',
  'listopada',
  'studenoga',
  'prosinca',
];

// Nominative, as in "Listopad 2026.".
const _monthTitles = [
  'Siječanj',
  'Veljača',
  'Ožujak',
  'Travanj',
  'Svibanj',
  'Lipanj',
  'Srpanj',
  'Kolovoz',
  'Rujan',
  'Listopad',
  'Studeni',
  'Prosinac',
];

/// Midnight of the same day, so dates can be compared with ==.
DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

/// Monday of the week [date] is in.
///
/// Uses DateTime(y, m, d - n) instead of subtract(Duration(days: n)):
/// a "day" isn't always 24 hours when clocks change for summer time.
DateTime mondayOf(DateTime date) =>
    DateTime(date.year, date.month, date.day - (date.weekday - 1));

DateTime addDays(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// "08:15"
String formatTime(DateTime time) {
  final hours = time.hour.toString().padLeft(2, '0');
  final minutes = time.minute.toString().padLeft(2, '0');
  return '$hours:$minutes';
}

/// "Listopad 2026."
String formatMonthYear(DateTime date) =>
    '${_monthTitles[date.month - 1]} ${date.year}.';

/// Mon–Sat of [monday]'s week: "19. – 24. 10." or "28. 9. – 3. 10."
String formatWeekRange(DateTime monday) {
  final saturday = addDays(monday, 5);
  final start = monday.month == saturday.month
      ? '${monday.day}.'
      : '${monday.day}. ${monday.month}.';
  return '$start – ${saturday.day}. ${saturday.month}.';
}

/// Number of days in [date]'s month (day 0 of next month = last day).
int daysInMonth(DateTime date) => DateTime(date.year, date.month + 1, 0).day;

/// "Četvrtak, 22.10.2026."
String formatNumericDate(DateTime date) =>
    '${_dayNames[date.weekday - 1]}, ${date.day}.${date.month}.${date.year}.';

/// "Četvrtak, 22. listopada"
String formatLongDate(DateTime date) =>
    '${_dayNames[date.weekday - 1]}, ${date.day}. ${_monthNames[date.month - 1]}';

/// Winter semester: October–February; summer: March–September.
bool _isWinter(DateTime day) => day.month >= 10 || day.month <= 2;

/// "Zimski semestar" / "Ljetni semestar" for [day].
String semesterName(DateTime day) =>
    _isWinter(day) ? 'Zimski semestar' : 'Ljetni semestar';

/// The first day of [day]'s semester: 1 October or 1 March.
DateTime semesterStart(DateTime day) {
  if (!_isWinter(day)) return DateTime(day.year, 3, 1);
  // January and February belong to the winter semester of the year before.
  return DateTime(day.month >= 10 ? day.year : day.year - 1, 10, 1);
}
