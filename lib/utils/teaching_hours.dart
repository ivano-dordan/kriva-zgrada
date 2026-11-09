/// Attendance is counted in teaching hours (nastavni sati) of 45 minutes.
const teachingHourMinutes = 45;

/// Teaching hours in a class from [start] to [end], at least 1.
///
/// FERIT's blocks include 15-minute breaks, so rounding down works out:
/// 08:00–09:30 (90 min) → 2, 11:30–14:30 (180 min) → 4,
/// 09:45–13:00 (195 min) → 4.
int teachingHoursBetween(DateTime start, DateTime end) {
  final hours = end.difference(start).inMinutes ~/ teachingHourMinutes;
  return hours < 1 ? 1 : hours;
}

/// "1 nastavni sat", "2 nastavna sata", "5 nastavnih sati".
String teachingHoursLabel(int hours) => '$hours ${teachingHoursWord(hours)}';

/// The words that go after [hours]: "nastavni sat", "nastavna sata" or
/// "nastavnih sati".
///
/// Croatian picks the form from the last digits: …1 (but not …11) is
/// singular, …2–4 (but not …12–14) is the "paucal" form, everything else
/// is plural – so also "21 nastavni sat" and "22 nastavna sata".
String teachingHoursWord(int hours) {
  final lastDigit = hours % 10;
  final lastTwo = hours % 100;
  if (lastDigit == 1 && lastTwo != 11) return 'nastavni sat';
  if (lastDigit >= 2 && lastDigit <= 4 && (lastTwo < 12 || lastTwo > 14)) {
    return 'nastavna sata';
  }
  return 'nastavnih sati';
}
