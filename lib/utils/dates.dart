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

/// "Četvrtak, 22.10.2026."
String formatNumericDate(DateTime date) =>
    '${_dayNames[date.weekday - 1]}, ${date.day}.${date.month}.${date.year}.';

/// "Četvrtak, 22. listopada"
String formatLongDate(DateTime date) =>
    '${_dayNames[date.weekday - 1]}, ${date.day}. ${_monthNames[date.month - 1]}';
