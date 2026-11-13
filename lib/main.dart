import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ferit_raspored/data/attendance_store.dart';
import 'package:ferit_raspored/data/reminder_service.dart';
import 'package:ferit_raspored/data/schedule_cache.dart';
import 'package:ferit_raspored/providers/attendance_provider.dart';
import 'package:ferit_raspored/providers/reminder_provider.dart';
import 'package:ferit_raspored/providers/schedule_provider.dart';
import 'package:ferit_raspored/providers/settings_provider.dart';
import 'package:ferit_raspored/screens/groups_screen.dart';
import 'package:ferit_raspored/screens/home_screen.dart';
import 'package:ferit_raspored/screens/welcome_screen.dart';
import 'package:ferit_raspored/theme/app_colors.dart';

Future<void> main() async {
  // Needed before using plugins (like shared_preferences) ahead of runApp.
  WidgetsFlutterBinding.ensureInitialized();
  // Portrait only: the timeline is built for a tall screen. (Also set in
  // AndroidManifest.xml and Info.plist, so even the launch screen
  // doesn't rotate.)
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final prefs = await SharedPreferences.getInstance();
  await addMissingGroupDates(prefs, DateTime.now());
  // The app's private folder for files that aren't documents (Android:
  // /data/data/…/files, iOS: Library/Application Support).
  final appFolder = await getApplicationSupportDirectory();
  final cache = FileScheduleCache(Directory('${appFolder.path}/schedule'));
  // Attendance marks: read once here, so screens have them right away.
  final attendance = await FileAttendanceStore.open(
    File('${appFolder.path}/attendance.json'),
  );
  // Tidy up weeks older than a year, without making the start wait for it.
  unawaited(
    cache.deleteWeeksBefore(DateTime.now().subtract(const Duration(days: 365))),
  );

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        scheduleCacheProvider.overrideWithValue(cache),
        attendanceStoreProvider.overrideWithValue(attendance),
        reminderServiceProvider.overrideWithValue(LocalReminderService()),
      ],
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

    // Onboarding: Početni zaslon -> Korak 1 (study, opened by "Započni")
    // -> Korak 2 (groups) -> HomeScreen (Dan / Kalendar / Postavke).
    final Widget home;
    if (!hasStudy) {
      home = const WelcomeScreen();
    } else if (!hasGroups) {
      home = const GroupsScreen();
    } else {
      home = const HomeScreen();
    }

    return MaterialApp(
      // Launcher / recent-apps name. The welcome screen still says
      // "Neslužbeni FERIT raspored".
      title: 'Moj raspored',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.navy),
        textTheme: GoogleFonts.interTextTheme(),
        scaffoldBackgroundColor: AppColors.bg,
      ),
      home: home,
    );
  }
}
