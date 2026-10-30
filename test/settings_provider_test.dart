import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ferit_raspored/providers/settings_provider.dart';

Future<ProviderContainer> _container() async {
  SharedPreferences.setMockInitialValues({
    'studyCode': '3-59',
    'studyName': 'PI 3. godina',
    'myGroups': ['PI-PR', 'PI-LV1'],
  });
  final prefs = await SharedPreferences.getInstance();
  return ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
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
}
