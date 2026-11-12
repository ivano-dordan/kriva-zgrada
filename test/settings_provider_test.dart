import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ferit_raspored/providers/reminder_provider.dart';
import 'package:ferit_raspored/providers/settings_provider.dart';
import 'package:ferit_raspored/providers/time_provider.dart';

/// "Today" for the container; change it, then invalidate todayProvider.
var _today = DateTime(2026, 11, 9);

Future<ProviderContainer> _container() async {
  _today = DateTime(2026, 11, 9);
  SharedPreferences.setMockInitialValues({
    'studyCode': '3-59',
    'studyName': 'PI 3. godina',
    'myGroups': ['PI-PR', 'PI-LV1'],
  });
  final prefs = await SharedPreferences.getInstance();
  return ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      todayProvider.overrideWith((ref) => _today),
    ],
  );
}

void main() {
  test('choosing a different study clears the saved groups', () async {
    final container = await _container();
    addTearDown(container.dispose);

    await container
        .read(studyProvider.notifier)
        .save(const SavedStudy(code: '1-65', name: 'IKT 1. godina'));

    expect(container.read(studyProvider)?.code, '1-65');
    expect(container.read(myGroupsProvider), isNull);
  });

  test('choosing the same study again keeps the groups', () async {
    final container = await _container();
    addTearDown(container.dispose);

    await container
        .read(studyProvider.notifier)
        .save(const SavedStudy(code: '3-59', name: 'PI 3. godina'));

    expect(container.read(myGroupsProvider), {'PI-PR', 'PI-LV1'});
  });

  test('groups remember the day they were added', () async {
    final container = await _container();
    addTearDown(container.dispose);
    final dates = container.read(groupAddedDatesProvider.notifier);

    // Today: 9.11.2026 (set in _container).
    await container.read(myGroupsProvider.notifier).save({'PI-PR', 'PI-LV1'});
    expect(container.read(groupAddedDatesProvider), {
      'PI-PR': DateTime(2026, 11, 9),
      'PI-LV1': DateTime(2026, 11, 9),
    });

    // 20.11.: PI-LV1 stays (keeps its day), PI-AV is new, PI-PR removed.
    _today = DateTime(2026, 11, 20);
    container.invalidate(todayProvider);
    await dates.keepOnly({'PI-LV1', 'PI-AV'});
    expect(
      container.read(groupAddedDatesProvider)['PI-LV1'],
      DateTime(2026, 11, 9),
    );
    expect(
      container.read(groupAddedDatesProvider)['PI-AV'],
      DateTime(2026, 11, 20),
    );
    expect(
      container.read(groupAddedDatesProvider).containsKey('PI-PR'),
      isFalse,
    );
  });

  test('older installs: saved groups get today as their day, once', () async {
    SharedPreferences.setMockInitialValues({
      'myGroups': ['PI-PR', 'PI-LV1'],
      'groupAddedDates': ['PI-PR=2026-10-01'],
    });
    final prefs = await SharedPreferences.getInstance();

    await addMissingGroupDates(prefs, DateTime(2026, 11, 9, 15, 30));

    expect(
      prefs.getStringList('groupAddedDates'),
      unorderedEquals([
        'PI-PR=2026-10-01', // kept
        'PI-LV1=2026-11-09', // filled in, without the time of day
      ]),
    );
  });

  test('a saved "5 min" (no longer offered) falls back to 15', () async {
    SharedPreferences.setMockInitialValues({'reminderMinutes': 5});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    expect(container.read(reminderSettingsProvider).minutesBefore, 15);
  });
}
