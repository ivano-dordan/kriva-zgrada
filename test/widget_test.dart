import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ferit_raspored/data/dummy_lectures.dart';
import 'package:ferit_raspored/main.dart';
import 'package:ferit_raspored/models/lecture.dart';
import 'package:ferit_raspored/models/study_program.dart';
import 'package:ferit_raspored/providers/schedule_provider.dart';
import 'package:ferit_raspored/providers/settings_provider.dart';

const _myGroups = ['PI-PR', 'PI-PR1', 'PI-AV', 'PI-AV1', 'PI-LV1', 'PI-KV1'];
const _savedSetup = {
  'studyCode': '3-59',
  'studyName': 'PI 3. godina',
  'myGroups': _myGroups,
};

const _programs = [
  StudyProgram(
    category: StudyCategory.undergraduate,
    name: 'Računarstvo',
    options: [
      StudyOption(code: '3-59', year: 3, track: 'PI'),
      StudyOption(code: '3-60', year: 3, track: 'RI'),
    ],
  ),
];

/// Starts the app with fake saved settings and a fake schedule, so the
/// tests never touch the phone's storage or FERIT's server.
Future<SharedPreferences> _startApp(
  WidgetTester tester, {
  required Map<String, Object> saved,
  required FutureOr<List<Lecture>> Function(Ref ref) schedule,
}) async {
  SharedPreferences.setMockInitialValues(saved);
  final prefs = await SharedPreferences.getInstance();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        scheduleProvider.overrideWith(schedule),
        studyProgramsProvider.overrideWith((ref) => _programs),
      ],
      child: const MyApp(),
    ),
  );
  await tester.pumpAndSettle();
  return prefs;
}

void main() {
  testWidgets('shows only my groups, matched exactly', (tester) async {
    await _startApp(
      tester,
      saved: _savedSetup,
      schedule: (ref) => dummyLectures,
    );

    expect(find.text('Moji termini'), findsOneWidget);
    expect(find.textContaining('PI-AV1'), findsOneWidget);
    expect(find.textContaining('PI-AV2'), findsNothing);
    expect(find.textContaining('PI-PR1'), findsOneWidget);
    expect(find.textContaining('PI-PR2'), findsNothing);
  });

  testWidgets('shows a retry button when the download fails', (tester) async {
    await _startApp(
      tester,
      saved: _savedSetup,
      schedule: (ref) => throw Exception('offline'),
    );

    expect(find.text('Pokušaj ponovno'), findsOneWidget);
  });

  testWidgets('first launch: welcome, study, groups, then my classes', (
    tester,
  ) async {
    final prefs = await _startApp(
      tester,
      saved: {},
      schedule: (ref) => dummyLectures,
    );

    // Početni zaslon
    expect(
      find.text('Neslužbena aplikacija, nije povezana s FERIT-om.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Započni'));
    await tester.pumpAndSettle();

    // Korak 1
    expect(find.textContaining('Korak 1/2'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, '3.'));
    await tester.pump();
    await tester.tap(find.widgetWithText(ChoiceChip, 'PI'));
    await tester.pump();
    await tester.tap(find.text('Dalje: odaberi grupe'));
    await tester.pumpAndSettle();

    // Korak 2
    expect(find.text('PI 3. godina · Korak 2/2'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilterChip, 'PI-AV2'));
    await tester.pump();
    await tester.tap(find.text('Prikaži raspored'));
    await tester.pumpAndSettle();

    expect(find.text('Moji termini'), findsOneWidget);
    expect(find.textContaining('PI-AV2'), findsOneWidget);
    expect(find.textContaining('PI-AV1'), findsNothing);
    expect(prefs.getString('studyCode'), '3-59');
    expect(prefs.getStringList('myGroups'), ['PI-AV2']);
  });
}
