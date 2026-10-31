import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ferit_raspored/providers/schedule_provider.dart';

/// A container whose "today" is [today], so the selected day starts there.
ProviderContainer _startingOn(DateTime today) {
  final container = ProviderContainer(
    overrides: [todayProvider.overrideWithValue(today)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('next and previous day inside a week', () {
    final container = _startingOn(DateTime(2026, 10, 21)); // Wednesday
    final notifier = container.read(selectedDayProvider.notifier);

    notifier.nextDay();
    expect(container.read(selectedDayProvider), DateTime(2026, 10, 22));
    notifier.previousDay();
    notifier.previousDay();
    expect(container.read(selectedDayProvider), DateTime(2026, 10, 20));
  });

  test('skips Sunday in both directions, changing the week', () {
    final container = _startingOn(DateTime(2026, 10, 24)); // Saturday
    final notifier = container.read(selectedDayProvider.notifier);

    notifier.nextDay();
    expect(container.read(selectedDayProvider), DateTime(2026, 10, 26));
    expect(container.read(selectedWeekProvider), DateTime(2026, 10, 26));

    notifier.previousDay();
    expect(container.read(selectedDayProvider), DateTime(2026, 10, 24));
  });

  test('moving weeks keeps the weekday, also over month ends', () {
    final container = _startingOn(DateTime(2026, 10, 29)); // Thursday
    final notifier = container.read(selectedDayProvider.notifier);

    notifier.moveWeeks(1);
    expect(container.read(selectedDayProvider), DateTime(2026, 11, 5));
    notifier.moveWeeks(-2);
    expect(container.read(selectedDayProvider), DateTime(2026, 10, 22));
  });
}
