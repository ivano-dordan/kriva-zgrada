import 'package:flutter_test/flutter_test.dart';

import 'package:ferit_raspored/utils/dates.dart';

void main() {
  test('Monday of any day in the week', () {
    expect(mondayOf(DateTime(2026, 10, 22)), DateTime(2026, 10, 19));
    expect(mondayOf(DateTime(2026, 10, 19)), DateTime(2026, 10, 19));
    // Sunday belongs to the week that started six days earlier.
    expect(mondayOf(DateTime(2026, 10, 25)), DateTime(2026, 10, 19));
    // Across a month boundary.
    expect(mondayOf(DateTime(2026, 10, 1)), DateTime(2026, 9, 28));
  });

  test('week range label', () {
    expect(formatWeekRange(DateTime(2026, 10, 19)), '19. – 24. 10.');
    expect(formatWeekRange(DateTime(2026, 9, 28)), '28. 9. – 3. 10.');
  });

  test('month title and length', () {
    expect(formatMonthYear(DateTime(2026, 10)), 'Listopad 2026.');
    expect(daysInMonth(DateTime(2026, 10)), 31);
    expect(daysInMonth(DateTime(2028, 2)), 29); // leap year
  });

  test('adding days across the summer-time change', () {
    // Clocks go back on 25.10.2026; a "day" that night is 25 hours.
    expect(addDays(DateTime(2026, 10, 24), 1), DateTime(2026, 10, 25));
    expect(addDays(DateTime(2026, 10, 25), 1), DateTime(2026, 10, 26));
  });
}
