import 'package:flutter/material.dart';

import 'package:ferit_raspored/data/dummy_lectures.dart';
import 'package:ferit_raspored/screens/lectures_screen.dart';

const myGroups = {'PI-PR', 'PI-AV', 'PI-AV1', 'PI-LV1', 'PI-KV1'};

void main() {
  runApp(const MyApp());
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
