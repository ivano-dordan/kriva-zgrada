import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Loaded once in main() before the app starts, then overridden there.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Overridden in main()'),
);

/// The groups the student picked in Korak 2, or null if not picked yet.
class MyGroupsNotifier extends Notifier<Set<String>?> {
  static const _key = 'myGroups';

  @override
  Set<String>? build() {
    final saved = ref.watch(sharedPreferencesProvider).getStringList(_key);
    return saved?.toSet();
  }

  Future<void> save(Set<String> groups) async {
    await ref
        .read(sharedPreferencesProvider)
        .setStringList(_key, groups.toList());
    state = groups;
  }
}

final myGroupsProvider = NotifierProvider<MyGroupsNotifier, Set<String>?>(
  MyGroupsNotifier.new,
);
