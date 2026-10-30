import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ferit_raspored/providers/settings_provider.dart';
import 'package:ferit_raspored/screens/groups_screen.dart';
import 'package:ferit_raspored/screens/lectures_screen.dart';
import 'package:ferit_raspored/screens/study_screen.dart';

Future<void> main() async {
  // Needed before using plugins (like shared_preferences) ahead of runApp.
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasStudy = ref.watch(studyProvider) != null;
    final hasGroups = ref.watch(myGroupsProvider) != null;

    // Onboarding order: Korak 1 (study) -> Korak 2 (groups) -> Moji termini.
    final Widget home;
    if (!hasStudy) {
      home = const StudyScreen();
    } else if (!hasGroups) {
      home = const GroupsScreen();
    } else {
      home = const LecturesScreen();
    }

    return MaterialApp(
      title: 'FERIT Raspored',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0F2A5C)),
      ),
      home: home,
    );
  }
}
