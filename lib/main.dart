import 'package:flutter/material.dart';

import 'package:ferit_raspored/data/dummy_lectures.dart';
import 'package:ferit_raspored/data/ferit_api.dart';
import 'package:ferit_raspored/screens/lectures_screen.dart';

const myGroups = {'PI-PR', 'PI-AV', 'PI-AV1', 'PI-LV1', 'PI-KV1'};

void main() {
  _debugFetch(); // no await: the app starts while the download runs
  runApp(const MyApp());
}

// Temporary check of the download – removed in phase 3.
Future<void> _debugFetch() async {
  try {
    final html = await fetchSchedulePage(DateTime(2026, 10, 19), '3-59');
    debugPrint('Preuzeto ${html.length} znakova');
    debugPrint('Blokova s grupom: ${'Otvori grupu'.allMatches(html).length}');
  } catch (error) {
    debugPrint('Greška: $error');
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Classes without a group label are shown to everyone.
    final myLectures = dummyLectures
        .where(
          (lecture) =>
              lecture.group == null || myGroups.contains(lecture.group),
        )
        .toList();

    return MaterialApp(
      title: 'FERIT Raspored',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0F2A5C)),
      ),
      home: LecturesScreen(lectures: myLectures),
    );
  }
}
