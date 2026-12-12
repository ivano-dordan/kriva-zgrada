import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kriva_zgrada/data/dummy_lectures.dart';
import 'package:kriva_zgrada/data/attendance_store.dart';
import 'package:kriva_zgrada/data/reminder_service.dart';
import 'package:kriva_zgrada/data/reminders.dart';
import 'package:kriva_zgrada/data/schedule_cache.dart';
import 'package:kriva_zgrada/main.dart';
import 'package:kriva_zgrada/models/attendance.dart';
import 'package:kriva_zgrada/models/lecture.dart';
import 'package:kriva_zgrada/models/study_program.dart';
import 'package:kriva_zgrada/models/week_schedule.dart';
import 'package:kriva_zgrada/providers/attendance_provider.dart';
import 'package:kriva_zgrada/providers/reminder_provider.dart';
import 'package:kriva_zgrada/providers/schedule_provider.dart';
import 'package:kriva_zgrada/providers/settings_provider.dart';
import 'package:kriva_zgrada/screens/attendance_list_screen.dart';
import 'package:kriva_zgrada/screens/lectures_screen.dart';
import 'package:kriva_zgrada/screens/settings_screen.dart';
import 'package:kriva_zgrada/theme/app_colors.dart';
import 'package:kriva_zgrada/widgets/app_header.dart';
import 'package:kriva_zgrada/widgets/app_logo.dart';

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

// The dummy week starts on Monday 19.10.2026.
final _monday = DateTime(2026, 10, 19);
final _dummyWeek = WeekSchedule(
  lectures: dummyLectures,
  weekLabel: '4. nastavni tj.',
);

/// Instead of real notifications: remembers what would be scheduled.
class _FakeReminders implements ReminderService {
  _FakeReminders({this.allowed = true});

  final bool allowed;
  List<Reminder> scheduled = [];

  @override
  Future<bool> requestPermission() async => allowed;

  @override
  Future<void> replaceAll(List<Reminder> reminders) async =>
      scheduled = reminders;
}

/// Podsjetnici is low in Postavke: a ListView only builds what's near the
/// screen, so scroll until its switch exists and is visible.
Future<void> _scrollToSwitch(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.byType(Switch),
    200,
    scrollable: find
        .descendant(
          of: find.byType(SettingsScreen),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
}

/// Starts the app with fake saved settings, a fake "today" and a fake
/// schedule, so the tests never touch the phone's storage or FERIT's server.
Future<SharedPreferences> _startApp(
  WidgetTester tester, {
  required Map<String, Object> saved,
  bool offline = false,
  WeekSchedule? week,
  // A different fake week per study code, e.g. {'3-60': …}.
  Map<String, WeekSchedule> weekByStudy = const {},
  // false: don't wait for animations, to look at them halfway.
  bool settle = true,
  // Filled with the Mondays the app loads / downloads from (fake) FERIT.
  List<DateTime>? loads,
  List<DateTime>? downloads,
  // …and the study code of each download.
  List<String>? downloadedCodes,
  _FakeReminders? reminders,
  // Where attendance marks go; and what time it is (default Mon 19.10 7:00).
  MemoryAttendanceStore? attendance,
  DateTime? now,
}) async {
  // Phone-sized screen, like the design frame (390 × 844).
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues(saved);
  final prefs = await SharedPreferences.getInstance();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        todayProvider.overrideWithValue(_monday),
        // Monday 19.10.2026, 7:00 – before the day's first class.
        clockProvider.overrideWithValue(() => now ?? DateTime(2026, 10, 19, 7)),
        attendanceStoreProvider.overrideWithValue(
          attendance ?? MemoryAttendanceStore(),
        ),
        reminderServiceProvider.overrideWithValue(
          reminders ?? _FakeReminders(),
        ),
        scheduleCacheProvider.overrideWithValue(MemoryScheduleCache()),
        weekDownloaderProvider.overrideWithValue((studyCode, monday) async {
          downloads?.add(monday);
          downloadedCodes?.add(studyCode);
          return week ?? _dummyWeek;
        }),
        scheduleProvider.overrideWith((ref, monday) {
          loads?.add(monday);
          return offline
              ? throw Exception('offline')
              : weekByStudy[ref.watch(studyProvider)?.code] ??
                    week ??
                    _dummyWeek;
        }),
        studyProgramsProvider.overrideWith((ref) => _programs),
      ],
      child: const MyApp(),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(); // let the fake downloads finish
  }
  return prefs;
}

void main() {
  // Use the default font in tests instead of downloading Inter.
  GoogleFonts.config.allowRuntimeFetching = false;

  testWidgets('shows only my groups for the selected day', (tester) async {
    await _startApp(tester, saved: _savedSetup);

    expect(find.text('Ponedjeljak, 19. listopada'), findsOneWidget);
    expect(find.text('4. nastavni tj.'), findsOneWidget);
    expect(find.textContaining('PI-AV1'), findsOneWidget);
    expect(find.textContaining('PI-AV2'), findsNothing);
    // Wednesday's class isn't shown on Monday.
    expect(find.textContaining('PI-PR1'), findsNothing);

    await tester.tap(find.text('Sri'));
    await tester.pumpAndSettle();

    expect(find.text('Srijeda, 21. listopada'), findsOneWidget);
    expect(find.textContaining('PI-PR1'), findsOneWidget);
    expect(find.textContaining('PI-PR2'), findsNothing);
  });

  testWidgets('swipe the timeline for days, the day buttons for weeks', (
    tester,
  ) async {
    await _startApp(tester, saved: _savedSetup);
    expect(find.text('Ponedjeljak, 19. listopada'), findsOneWidget);

    // fling = a quick swipe: finger moves 300 px left at 1000 px/s.
    await tester.fling(
      find.text('Ponedjeljak, 19. listopada'),
      const Offset(-300, 0),
      1000,
    );
    await tester.pumpAndSettle();
    expect(find.text('Utorak, 20. listopada'), findsOneWidget);

    // Back past Monday: the previous week's Saturday.
    for (var i = 0; i < 2; i++) {
      await tester.fling(find.byType(ListView), const Offset(300, 0), 1000);
      await tester.pumpAndSettle();
    }
    expect(find.text('Subota, 17. listopada'), findsOneWidget);

    // Swiping the day buttons moves a whole week, same weekday.
    await tester.fling(find.text('Sub'), const Offset(-300, 0), 1000);
    // Halfway through the animation both weeks' buttons are on screen:
    // the old one (17.) sliding out, the new one (24.) sliding in.
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('17'), findsOneWidget);
    expect(find.text('24'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('17'), findsNothing);
    expect(find.text('Subota, 24. listopada'), findsOneWidget);

    // A slow drag isn't a swipe.
    await tester.drag(find.byType(ListView), const Offset(-40, 0));
    await tester.pumpAndSettle();
    expect(find.text('Subota, 24. listopada'), findsOneWidget);
  });

  testWidgets('Svi termini shows every group, mine marked', (tester) async {
    await _startApp(tester, saved: _savedSetup);

    await tester.tap(find.text('Svi termini'));
    await tester.pumpAndSettle();

    expect(find.textContaining('PI-AV1'), findsOneWidget);
    expect(find.textContaining('PI-AV2'), findsOneWidget);

    // AV1 and AV2 run at the same time -> side by side, same width.
    final av1 = tester.getRect(find.textContaining('PI-AV1'));
    final av2 = tester.getRect(find.textContaining('PI-AV2'));
    expect(av1.top, av2.top);
    expect(av1.left, lessThan(av2.left));

    // People icon on my classes only: AV1 is mine, AV2 isn't.
    final mine = find.byIcon(Icons.people_outline);
    final av1Card = find
        .ancestor(
          of: find.textContaining('PI-AV1'),
          matching: find.byType(GestureDetector),
        )
        .first; // the closest one is the card
    final av2Card = find
        .ancestor(
          of: find.textContaining('PI-AV2'),
          matching: find.byType(GestureDetector),
        )
        .first; // the closest one is the card
    expect(find.descendant(of: av1Card, matching: mine), findsOneWidget);
    expect(find.descendant(of: av2Card, matching: mine), findsNothing);

    // A full-width card (Monday's PI-PR lecture): icon at the right end,
    // inside the card's 8 px padding.
    final prCard = find
        .ancestor(
          of: find.textContaining('PI-PR ·'),
          matching: find.byType(GestureDetector),
        )
        .first; // the closest one is the card
    final prIcon = find.descendant(of: prCard, matching: mine);
    expect(tester.getRect(prIcon).right, tester.getRect(prCard).right - 8);

    await tester.tap(find.text('Moji termini'));
    await tester.pumpAndSettle();

    expect(find.textContaining('PI-AV2'), findsNothing);
    // In Moji termini everything is mine, so no icons.
    expect(find.byIcon(Icons.people_outline), findsNothing);
  });

  testWidgets('Dan, Kalendar and Postavke headers line up', (tester) async {
    await _startApp(tester, saved: _savedSetup);

    // Dan's header has more below (mode switch, days), so compare the logo
    // and the header's first row (logo + chip/title).
    final rows = <Rect>[];
    for (final tab in ['Dan', 'Kalendar', 'Postavke']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      final logo = find.byType(AppLogo).hitTestable();
      rows.add(tester.getRect(logo));
    }
    expect(rows.toSet(), hasLength(1)); // same size and place everywhere
    // Kalendar and Postavke headers have nothing below: same height.
    await tester.tap(find.text('Kalendar').last);
    await tester.pumpAndSettle();
    final calendar = tester.getSize(find.byType(AppHeader).hitTestable());
    await tester.tap(find.text('Postavke').last);
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(AppHeader).hitTestable()), calendar);
  });

  testWidgets('kolokvij: yellow day and card, pen, Napomena', (tester) async {
    final lab = dummyLectures.firstWhere((l) => l.group == 'PI-LV1');
    final exam = Lecture(
      subject: lab.subject,
      type: lab.type,
      start: lab.start,
      end: lab.end,
      room: lab.room,
      professor: lab.professor,
      group: lab.group,
      occurrence: lab.occurrence,
      totalOccurrences: lab.totalOccurrences,
      note: 'kontrolna zadaća',
    );
    await _startApp(
      tester,
      saved: _savedSetup,
      week: WeekSchedule(lectures: [exam]),
    );

    // Day buttons are Material widgets with a shape: Uto has the border.
    BorderSide dayBorder(String name) {
      final material = tester.widget<Material>(
        find
            .ancestor(of: find.text(name), matching: find.byType(Material))
            .first,
      );
      return (material.shape! as RoundedRectangleBorder).side;
    }

    expect(dayBorder('Uto').color, AppColors.accentYellow);
    expect(dayBorder('Pon'), BorderSide.none);

    await tester.tap(find.text('Uto'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);

    await tester.tap(find.text(exam.subject));
    await tester.pumpAndSettle();
    expect(find.text('Napomena').hitTestable(), findsOneWidget);
    expect(find.text('Kontrolna zadaća').hitTestable(), findsOneWidget);
  });

  testWidgets('every Detalji dialog is the same size', (tester) async {
    final full = dummyLectures.firstWhere((l) => l.group == 'PI-AV1');
    // Like many makeup classes on FERIT: no group, professor or count.
    final bare = Lecture(
      // Short texts: in tests every letter is as wide as the font size, so
      // longer ones would wrap where they don't on a phone.
      subject: 'Fizika',
      type: LectureType.unknown,
      start: DateTime(2026, 10, 19, 14),
      end: DateTime(2026, 10, 19, 15, 30),
      room: 'P1',
      professor: '',
      occurrence: 0,
      totalOccurrences: 0,
      note: 'Nadoknada',
    );
    await _startApp(
      tester,
      saved: _savedSetup,
      week: WeekSchedule(lectures: [full, bare]),
    );
    // Dialog fills the screen; the visible card is the Material inside.
    final card = find
        .descendant(of: find.byType(Dialog), matching: find.byType(Material))
        .first;
    // The equal-size part (info rows), above the Prisutnost section: the
    // Stack holding the invisible sizing copy.
    final infoBlock = find
        .ancestor(of: find.byType(Visibility), matching: find.byType(Stack))
        .first;

    await tester.tap(find.text(full.subject));
    await tester.pumpAndSettle();
    final fullCard = tester.getRect(card);
    final fullInfo = tester.getRect(infoBlock);
    final fullBadge = tester.getRect(find.text('AV · Auditorne vježbe').first);
    // The progress bar ends at the bottom of the info part.
    expect(
      tester.getRect(find.byType(LinearProgressIndicator).first).bottom,
      fullInfo.bottom,
    );
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    await tester.tap(find.text(bare.subject));
    await tester.pumpAndSettle();
    // Both haven't started yet (7:00), so both end with the same line.
    expect(tester.getRect(card).size, fullCard.size);
    final bareInfo = tester.getRect(infoBlock);
    expect(bareInfo.size, fullInfo.size);
    // Info starts at the same height as in a full dialog…
    expect(tester.getRect(find.text('Nepoznato').first).top, fullBadge.top);
    // …and the note box ends where the progress bar would: at the bottom.
    // .last: the real details come after the invisible sizing copy.
    final noteBox = find
        .ancestor(
          of: find.text('Napomena').last,
          matching: find.byType(Container),
        )
        .first;
    expect(tester.getRect(noteBox).bottom, bareInfo.bottom);
  });

  group('Prisutnost in Detalji', () {
    // Monday's AV1 class: Baze podataka, 11:00–12:30 = 2 teaching hours.
    final av1 = dummyLectures.firstWhere((l) => l.group == 'PI-AV1');
    final afterClass = DateTime(2026, 10, 19, 13);

    Future<void> openAv1(WidgetTester tester) async {
      await tester.tap(find.textContaining('PI-AV1'));
      await tester.pumpAndSettle();
    }

    Future<void> tapText(WidgetTester tester, String text) async {
      await tester.ensureVisible(find.text(text));
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    testWidgets('before the class starts: only a hint', (tester) async {
      await _startApp(tester, saved: _savedSetup); // 7:00
      await openAv1(tester);

      expect(
        find.text('Prisutnost možeš označiti kad termin počne.'),
        findsOneWidget,
      );
      expect(find.text('Prisutan'), findsNothing);
    });

    testWidgets('mark, partly there, unmark – and it is saved', (tester) async {
      final store = MemoryAttendanceStore();
      await _startApp(
        tester,
        saved: _savedSetup,
        attendance: store,
        now: afterClass,
      );
      await openAv1(tester);
      expect(find.text('Bio sam samo dio termina'), findsNothing);

      await tapText(tester, 'Prisutan');
      expect(store.saved.single.status, AttendanceStatus.prisutan);
      expect(store.saved.single.attendedHours, 2);

      // Partly there: the stepper starts one hour lower, at 1 / 2.
      await tapText(tester, 'Bio sam samo dio termina');
      expect(find.text('1 / 2'), findsOneWidget);
      expect(find.text('nastavna sata'), findsOneWidget);
      await tapText(tester, 'Spremi');
      expect(store.saved.single.status, AttendanceStatus.djelomicno);
      expect(store.saved.single.attendedHours, 1);
      expect(find.text('Djelomično · 1 / 2 nastavna sata'), findsOneWidget);
      // Prisutan stays unselected-looking, filled light green for 1 of 2.
      // (Inside the dialog: the card behind it has a half-filled ✓ too.)
      final fill = tester.widget<FractionallySizedBox>(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(FractionallySizedBox),
        ),
      );
      expect(fill.widthFactor, 0.5);

      // The half-filled ✓ on the card behind: its outline is drawn on top
      // (foregroundDecoration), so the fill can't cover it.
      final circle = tester.widget<Container>(
        find
            .ancestor(
              of: find
                  .descendant(
                    of: find.byType(LecturesScreen),
                    matching: find.byType(FractionallySizedBox),
                  )
                  .first,
              matching: find.byType(Container),
            )
            .first,
      );
      expect((circle.foregroundDecoration! as BoxDecoration).border, isNotNull);

      // Prisutan from "partly" = all of it; tapping it again unmarks.
      await tapText(tester, 'Prisutan');
      expect(store.saved.single.status, AttendanceStatus.prisutan);
      await tapText(tester, 'Prisutan');
      expect(store.saved, isEmpty);

      // Odsutan: no "partly there" link.
      await tapText(tester, 'Odsutan');
      expect(store.saved.single.status, AttendanceStatus.odsutan);
      expect(find.text('Bio sam samo dio termina'), findsNothing);
    });

    testWidgets('icon and label are centered in each button', (tester) async {
      // Half-size text: narrower than the button, like Inter on a phone.
      // (With the wide test font the labels fill the whole button, which
      // would hide content stuck to the left.)
      tester.platformDispatcher.textScaleFactorTestValue = 0.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _startApp(tester, saved: _savedSetup, now: afterClass);
      await openAv1(tester);
      await tapText(tester, 'Prisutan');
      await tapText(tester, 'Bio sam samo dio termina');
      await tapText(tester, 'Spremi'); // partly there: the filled look

      for (final (label, icon) in [
        ('Prisutan', Icons.check),
        ('Odsutan', Icons.close),
        ('Nije održano', Icons.remove),
      ]) {
        final button = find
            .ancestor(of: find.text(label), matching: find.byType(Material))
            .first;
        final center = tester.getRect(button).center.dx;
        expect(tester.getCenter(find.text(label)).dx, center, reason: label);
        expect(
          tester
              .getCenter(
                find.descendant(of: button, matching: find.byIcon(icon)),
              )
              .dx,
          center,
          reason: label,
        );
      }
    });

    testWidgets('the stepper stays between 0 and all hours', (tester) async {
      final store = MemoryAttendanceStore();
      await _startApp(
        tester,
        saved: _savedSetup,
        attendance: store,
        now: afterClass,
      );
      await openAv1(tester);
      await tapText(tester, 'Prisutan');
      await tapText(tester, 'Bio sam samo dio termina');

      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byTooltip('Više sati'));
        await tester.pump();
      }
      expect(find.text('2 / 2'), findsOneWidget); // stops at all hours
      await tapText(tester, 'Spremi');
      // All hours "partly" is just Prisutan.
      expect(store.saved.single.status, AttendanceStatus.prisutan);
    });

    testWidgets('a mark saved earlier shows when the app opens again', (
      tester,
    ) async {
      final saved = AttendanceRecord.forLecture(
        studyCode: '3-59',
        lecture: av1,
        status: AttendanceStatus.odsutan,
      );
      await _startApp(
        tester,
        saved: _savedSetup,
        attendance: MemoryAttendanceStore([saved]),
        now: afterClass,
      );
      await openAv1(tester);

      final odsutan = tester.widget<Material>(
        find
            .ancestor(of: find.text('Odsutan'), matching: find.byType(Material))
            .first,
      );
      expect(odsutan.color, const Color(0xFFC9382E)); // filled = selected
    });

    testWidgets('no Prisutnost for another group in Svi termini', (
      tester,
    ) async {
      await _startApp(tester, saved: _savedSetup, now: afterClass);
      await tester.tap(find.text('Svi termini'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('PI-AV2'));
      await tester.pumpAndSettle();

      expect(find.text('Prisutnost'), findsNothing);
      expect(find.text('Prisutan'), findsNothing);
    });
  });

  group('attendance marks on day cards', () {
    // My groups were added on 1.10.; it's Monday 19.10. at 11:30.
    final saved = {
      ..._savedSetup,
      'groupAddedDates': [for (final g in _myGroups) '$g=2026-10-01'],
    };
    Finder markLabeled(String label) => find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.label == label,
    );

    testWidgets('?, ✗ and nothing in Moji termini; none in Svi', (
      tester,
    ) async {
      final av1 = dummyLectures.firstWhere((l) => l.group == 'PI-AV1');
      await _startApp(
        tester,
        saved: saved,
        now: DateTime(2026, 10, 19, 11, 30),
        attendance: MemoryAttendanceStore([
          AttendanceRecord.forLecture(
            studyCode: '3-59',
            lecture: av1,
            status: AttendanceStatus.odsutan,
          ),
        ]),
      );

      // The lecture (8:15–10:45) is over and not marked: "?".
      // AV1 (11:00, still running) is marked: ✗ – marks show any time.
      // (Both are "Baze podataka", so the lecture is found by its time.)
      expect(markLabeled('Nije označeno'), findsOneWidget);
      expect(markLabeled('Odsutan'), findsOneWidget);
      final lecture = find
          .ancestor(
            of: find.text('08:15–10:45'),
            matching: find.byType(GestureDetector),
          )
          .first;
      expect(
        find.descendant(of: lecture, matching: markLabeled('Nije označeno')),
        findsOneWidget,
      );

      // Marking it in Detalji turns the "?" into ✓ straight away.
      await tester.tap(find.text('08:15–10:45'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Prisutan'));
      await tester.tap(find.text('Prisutan'));
      await tester.pumpAndSettle();
      // By tooltip: Odsutan and the ✗ mark use the same icon.
      await tester.tap(find.byTooltip('Zatvori'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(markLabeled('Nije označeno'), findsNothing);
      expect(markLabeled('Prisutan'), findsOneWidget);

      // Svi termini keeps its people icons and shows no marks.
      await tester.tap(find.text('Svi termini'));
      await tester.pumpAndSettle();
      expect(markLabeled('Prisutan'), findsNothing);
      expect(markLabeled('Odsutan'), findsNothing);
    });

    testWidgets('no "?" for classes before the groups were added', (
      tester,
    ) async {
      await _startApp(
        tester,
        saved: {
          ..._savedSetup,
          'groupAddedDates': [for (final g in _myGroups) '$g=2026-10-20'],
        },
        now: DateTime(2026, 10, 19, 23),
      );
      expect(markLabeled('Nije označeno'), findsNothing);
    });
  });

  testWidgets('Postavke Prisutnost: lowest first, then Sve, then a subject', (
    tester,
  ) async {
    AttendanceRecord mark(
      String subject,
      String group,
      AttendanceStatus s, {
      int? hours,
    }) => AttendanceRecord.forLecture(
      studyCode: '3-59',
      lecture: dummyLectures.firstWhere(
        (l) => l.subject == subject && l.group == group,
      ),
      status: s,
      attendedHours: hours,
    );
    await _startApp(
      tester,
      saved: _savedSetup,
      attendance: MemoryAttendanceStore([
        mark('Baze podataka', 'PI-PR', AttendanceStatus.prisutan), // 3/3
        mark('Baze podataka', 'PI-AV1', AttendanceStatus.odsutan), // 0/2
        mark(
          'Programsko inženjerstvo',
          'PI-LV1',
          AttendanceStatus.djelomicno,
          hours: 1,
        ), // 1/2
        mark('Operacijski sustavi', 'PI-PR', AttendanceStatus.prisutan),
        mark('Operacijski sustavi', 'PI-AV', AttendanceStatus.prisutan),
        mark('Engleski jezik II', 'PI-PR1', AttendanceStatus.nijeOdrzano),
      ]),
    );
    await tester.tap(find.text('Postavke'));
    await tester.pumpAndSettle();
    final settings = find.byType(SettingsScreen);
    expect(
      tester.widget<Text>(find.text('Postavke').first).style?.fontSize,
      headerTitleSize,
    );

    // 5 subjects with counted hours, only 4 shown, the lowest first.
    expect(
      find.descendant(
        of: settings,
        matching: find.byType(LinearProgressIndicator),
      ),
      findsNWidgets(4),
    );
    final zero = tester.getTopLeft(find.text('0/2'));
    final half = tester.getTopLeft(find.text('1/2'));
    expect(zero.dy, lessThan(half.dy));
    expect(find.text('Ispod 70 %'), findsNWidgets(2)); // 0 % and 50 %

    // Sve: every subject, also the one with only "nije održano".
    await tester.tap(find.text('Sve'));
    await tester.pumpAndSettle();
    expect(find.byType(AttendanceListScreen), findsOneWidget);
    expect(find.text('Engleski jezik II'), findsOneWidget);
    expect(find.text('0/0'), findsOneWidget);

    // One subject: the summary and its classes, with the group.
    await tester.tap(find.text('0/2'));
    await tester.pumpAndSettle();
    // Header: the subject as the title, the type below it.
    expect(
      find.descendant(
        of: find.byType(AppHeader),
        matching: find.text('Baze podataka'),
      ),
      findsOneWidget,
    );
    expect(find.text('AV · Auditorne vježbe'), findsOneWidget);
    // One line at the same size as every other header title.
    final title = tester.widget<Text>(
      find.descendant(
        of: find.byType(AppHeader),
        matching: find.text('Baze podataka'),
      ),
    );
    expect(title.maxLines, 1);
    expect(title.style?.fontSize, headerTitleSize);
    expect(find.text('Pon, 19.10. · PI-AV1'), findsOneWidget);
    expect(find.text('Odsutan · 0/2'), findsOneWidget);

    // Its Detalji is complete: professor and count come from the mark.
    await tester.tap(find.text('Pon, 19.10. · PI-AV1'));
    await tester.pumpAndSettle();
    expect(find.text('Marko Kovač').hitTestable(), findsOneWidget);
    expect(find.text('4/15').hitTestable(), findsOneWidget);
  });

  group('changing my study', () {
    final av1Mark = AttendanceRecord.forLecture(
      studyCode: '3-59',
      lecture: dummyLectures.firstWhere((l) => l.group == 'PI-AV1'),
      status: AttendanceStatus.prisutan,
    );
    // The app's own Riverpod container, to look at the saved marks.
    Map<String, AttendanceRecord> marks(WidgetTester tester) =>
        ProviderScope.containerOf(tester.element(find.byType(MyApp)))
            .read(attendanceProvider);

    Future<void> openPromijeni(WidgetTester tester) async {
      await tester.tap(find.text('Postavke'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Promijeni'));
      await tester.pumpAndSettle();
    }

    testWidgets('no marks: straight to Korak 1, no warning', (tester) async {
      await _startApp(tester, saved: _savedSetup);
      await openPromijeni(tester);
      expect(find.text('Promijeniti studij?'), findsNothing);
      expect(find.text('Korak 1/3'), findsOneWidget);
    });

    testWidgets('marks: warning; kept unless another study is saved', (
      tester,
    ) async {
      await _startApp(
        tester,
        saved: _savedSetup,
        attendance: MemoryAttendanceStore([av1Mark]),
      );

      // Odustani: stay in Postavke.
      await openPromijeni(tester);
      expect(find.text('Promijeniti studij?'), findsOneWidget);
      await tester.tap(find.text('Odustani'));
      await tester.pumpAndSettle();
      expect(find.text('Korak 1/3'), findsNothing);
      expect(marks(tester), hasLength(1));

      // Promijeni studij → Korak 1, then back: nothing deleted.
      await tester.tap(find.text('Promijeni'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Promijeni studij'));
      await tester.pumpAndSettle();
      expect(find.text('Korak 1/3'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      expect(marks(tester), hasLength(1));

      // The same study again: still kept.
      await tester.tap(find.text('Promijeni'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Promijeni studij'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sveučilišni prijediplomski'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dalje: odaberi grupe · PI 3. godina'));
      await tester.pumpAndSettle();
      expect(marks(tester), hasLength(1));

      // Another study (RI): saved, so the marks are gone.
      await tester.tap(find.text('Promijeni'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Promijeni studij'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sveučilišni prijediplomski'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('RI'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dalje: odaberi grupe · RI 3. godina'));
      await tester.pumpAndSettle();
      expect(marks(tester), isEmpty);
    });

    testWidgets('both warning buttons always use the same font size', (
      tester,
    ) async {
      double fontSize(String label) => tester
          .renderObject<RenderParagraph>(find.text(label))
          .text
          .style!
          .fontSize!;

      await _startApp(
        tester,
        saved: _savedSetup,
        attendance: MemoryAttendanceStore([av1Mark]),
      );
      await tester.tap(find.text('Postavke'));
      await tester.pumpAndSettle();

      // A normal and a narrow phone.
      for (final width in [390.0, 340.0]) {
        tester.view.physicalSize = Size(width, 844) * 3;
        await tester.pumpAndSettle();
        await tester.tap(find.text('Promijeni'));
        await tester.pumpAndSettle();

        expect(
          fontSize('Odustani'),
          fontSize('Promijeni studij'),
          reason: 'width $width',
        );
        // …and the same height on screen (a FittedBox would shrink one
        // visually while keeping its font size).
        expect(
          tester.getRect(find.text('Odustani')).height,
          tester.getRect(find.text('Promijeni studij')).height,
          reason: 'width $width',
        );
        await tester.tap(find.text('Odustani'));
        await tester.pumpAndSettle();
      }
    });

    testWidgets('the program chip is only a label now', (tester) async {
      await _startApp(
        tester,
        saved: _savedSetup,
        attendance: MemoryAttendanceStore([av1Mark]),
      );
      await tester.tap(find.text('PI 3. godina'));
      await tester.pumpAndSettle();
      // My study changes only in Postavke.
      expect(find.text('Promijeniti studij?'), findsNothing);
      expect(find.text('Korak 1/3'), findsNothing);
    });
  });

  group('browsing another study', () {
    Future<void> browseRi(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Pregledaj raspored drugog studija'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('RI'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Prikaži'));
      await tester.pumpAndSettle();
    }

    testWidgets('quick dialog → browse view → back to my schedule', (
      tester,
    ) async {
      final codes = <String>[];
      await _startApp(
        tester,
        saved: _savedSetup,
        downloadedCodes: codes,
        now: DateTime(2026, 10, 19, 13), // classes have started
      );

      await tester.tap(find.byTooltip('Pregledaj raspored drugog studija'));
      await tester.pumpAndSettle();
      // My study is pre-selected: Računarstvo, 3. godina, PI.
      expect(find.text('Pregledaj drugi studij'), findsOneWidget);
      expect(find.text('Sveučilišni prijediplomski'), findsOneWidget);
      expect(find.text('Računarstvo'), findsOneWidget);
      expect(find.text('3.'), findsOneWidget);
      await tester.tap(find.text('RI'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Prikaži'));
      await tester.pumpAndSettle();

      // The browse view: banner, always all classes, RI's week.
      expect(find.textContaining('Pregledavaš:'), findsOneWidget);
      expect(find.text('RI 3. godina'), findsOneWidget); // the chip
      expect(find.text('Pregledavaš: RI 3. godina'), findsOneWidget);
      // No Postavke while browsing; Dan and Kalendar stay.
      expect(find.text('Postavke'), findsNothing);
      expect(find.text('Kalendar'), findsOneWidget);
      expect(find.text('Moji termini'), findsNothing);
      expect(find.text('Svi termini'), findsOneWidget);
      expect(codes, contains('3-60'));
      expect(find.byIcon(Icons.people_outline), findsNothing);

      // A browsed class has no Prisutnost.
      await tester.tap(find.textContaining('PI-AV1'));
      await tester.pumpAndSettle();
      expect(find.text('Prisutnost'), findsNothing);
      await tester.tap(find.byTooltip('Zatvori'));
      await tester.pumpAndSettle();

      // Browse a later day, then back: my schedule, and today again.
      await tester.tap(find.text('Sri'));
      await tester.pumpAndSettle();
      expect(find.text('Srijeda, 21. listopada'), findsOneWidget);
      await tester.tap(find.byTooltip('Natrag na moj raspored'));
      await tester.pumpAndSettle();
      expect(find.text('Ponedjeljak, 19. listopada'), findsOneWidget);
      expect(find.textContaining('Pregledavaš:'), findsNothing);
      expect(find.text('Moji termini'), findsOneWidget);
      expect(find.text('PI 3. godina'), findsOneWidget);
      expect(find.text('Postavke'), findsOneWidget); // back in the pill
    });

    testWidgets('Drugi studij: Korak 1–2 in browse mode, nothing saved', (
      tester,
    ) async {
      final prefs = await _startApp(tester, saved: _savedSetup);
      await tester.tap(find.byTooltip('Pregledaj raspored drugog studija'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Drugi studij ili vrsta studija'));
      await tester.pumpAndSettle();

      // Korak 1 and 2 as "Pregledaj raspored", without step counters.
      expect(find.text('Pregledaj raspored'), findsOneWidget);
      expect(find.text('Korak 1/3'), findsNothing);
      await tester.tap(find.text('Sveučilišni prijediplomski'));
      await tester.pumpAndSettle();
      expect(find.text('Pregledaj raspored'), findsOneWidget);
      expect(find.text('Korak 2/3'), findsNothing);
      // The viewed study (mine) is pre-selected.
      expect(find.text('Prikaži raspored · PI 3. godina'), findsOneWidget);

      await tester.tap(find.text('RI'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Prikaži raspored · RI 3. godina'));
      await tester.pumpAndSettle();

      // Straight to the browse view: no Korak 3, my study untouched.
      expect(find.textContaining('Pregledavaš:'), findsOneWidget);
      expect(find.text('Korak 3/3'), findsNothing);
      expect(prefs.getString('studyCode'), '3-59');
      expect(prefs.getStringList('myGroups'), _myGroups);
    });

    testWidgets('from Kalendar, Prikaži opens Dan', (tester) async {
      await _startApp(tester, saved: _savedSetup);
      await tester.tap(find.text('Kalendar'));
      await tester.pumpAndSettle();
      await browseRi(tester);
      expect(find.textContaining('Pregledavaš:'), findsOneWidget);
      expect(find.byType(LecturesScreen).hitTestable(), findsWidgets);
    });

    testWidgets('picking my own study ends browsing', (tester) async {
      await _startApp(tester, saved: _savedSetup);
      await browseRi(tester);

      await tester.tap(find.byTooltip('Pregledaj raspored drugog studija'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('PI'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Prikaži'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Pregledavaš:'), findsNothing);
      expect(find.text('Moji termini'), findsOneWidget);
    });
  });

  testWidgets('short classes still show their name inside the card', (
    tester,
  ) async {
    Lecture lecture(String subject, int startHour, int minutes) => Lecture(
      subject: subject,
      type: LectureType.unknown,
      start: DateTime(2026, 10, 19, startHour),
      end: DateTime(2026, 10, 19, startHour).add(Duration(minutes: minutes)),
      room: 'P1',
      professor: '',
      occurrence: 0,
      totalOccurrences: 0,
    );
    await _startApp(
      tester,
      saved: _savedSetup,
      week: WeekSchedule(
        lectures: [
          lecture('Kratko', 9, 30), // 24 px tall
          lecture('Srednje', 11, 60), // 48 px
          lecture('Dugo', 13, 90), // 72 px
        ],
      ),
    );

    for (final name in ['Kratko', 'Srednje', 'Dugo']) {
      final text = find.textContaining(name);
      expect(text, findsOneWidget, reason: name);
      final card = tester.getRect(
        find.ancestor(of: text, matching: find.byType(GestureDetector)).first,
      );
      final rect = tester.getRect(text);
      expect(rect.top, greaterThanOrEqualTo(card.top), reason: name);
      expect(rect.bottom, lessThanOrEqualTo(card.bottom), reason: name);
    }
    // Only the tall card has room for "group · room".
    expect(find.text('[nepoznata grupa] · P1'), findsOneWidget);
  });

  testWidgets('tapping a class opens Detalji termina', (tester) async {
    await _startApp(tester, saved: _savedSetup);

    // Monday's AV1 class: Baze podataka, 11:00–12:30, K2-12, 4/15.
    await tester.tap(find.textContaining('PI-AV1'));
    await tester.pumpAndSettle();

    // Only text you can see and tap, not the dialog's invisible sizing copy.
    Finder shown(String text) => find.text(text).hitTestable();
    expect(shown('AV · Auditorne vježbe'), findsOneWidget);
    expect(shown('11:00 – 12:30'), findsOneWidget);
    expect(shown('Ponedjeljak, 19.10.2026.'), findsOneWidget);
    expect(shown('Marko Kovač'), findsOneWidget);
    expect(shown('Termin u semestru'), findsOneWidget);
    expect(shown('4/15'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(find.text('Termin u semestru'), findsNothing);
  });

  testWidgets('Postavke shows my choice and opens Korak 2', (tester) async {
    await _startApp(tester, saved: _savedSetup);

    await tester.tap(find.text('Postavke'));
    await tester.pumpAndSettle();

    expect(find.text('Moje grupe'), findsOneWidget);
    // Each group is its own chip.
    for (final group in _myGroups) {
      expect(find.text(group), findsOneWidget);
    }
    expect(
      find.text('Neslužbena aplikacija · podaci s ferit.unios.hr'),
      findsOneWidget,
    );

    await tester.tap(find.text('Uredi'));
    await tester.pumpAndSettle();
    expect(find.text('Korak 3/3'), findsOneWidget);

    // Saving goes back to Postavke.
    await tester.tap(find.text('Prikaži raspored'));
    await tester.pumpAndSettle();
    expect(find.text('Moje grupe'), findsOneWidget);

    // Back to Dan.
    await tester.tap(find.text('Dan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('PI-AV1'), findsOneWidget);
  });

  testWidgets('Kalendar: pick a day, then show its week in Dan', (
    tester,
  ) async {
    await _startApp(tester, saved: _savedSetup);

    await tester.tap(find.text('Kalendar'));
    await tester.pumpAndSettle();

    expect(find.text('Listopad 2026.'), findsOneWidget);
    expect(find.text('Zimski semestar'), findsOneWidget);
    expect(find.text('Prikaži tjedan 19. – 24. 10.'), findsOneWidget);

    // Picking a day only changes the button, Dan stays on Monday 19.10.
    await tester.tap(find.text('27'));
    await tester.pumpAndSettle();
    expect(find.text('Prikaži tjedan 26. – 31. 10.'), findsOneWidget);

    await tester.tap(find.text('Prikaži tjedan 26. – 31. 10.'));
    await tester.pumpAndSettle();

    expect(find.text('Utorak, 27. listopada'), findsOneWidget);
  });

  testWidgets('Kalendar month arrows go to November', (tester) async {
    await _startApp(tester, saved: _savedSetup);

    await tester.tap(find.text('Kalendar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Sljedeći mjesec'));
    await tester.pumpAndSettle();

    expect(find.text('Studeni 2026.'), findsOneWidget);
  });

  testWidgets('Promijeni studij: current study pre-selected, back arrow', (
    tester,
  ) async {
    final prefs = await _startApp(tester, saved: _savedSetup);

    await tester.tap(find.text('Postavke'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Promijeni'));
    await tester.pumpAndSettle();

    // Opened on top of Postavke: back arrow instead of the logo.
    expect(find.text('Korak 1/3'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back), findsOneWidget);

    await tester.tap(find.text('Sveučilišni prijediplomski'));
    await tester.pumpAndSettle();
    expect(find.text('Korak 2/3'), findsOneWidget);

    // 3. + PI already chosen, so "Dalje" works straight away and keeps
    // the groups (same study). Both study screens close together.
    await tester.tap(find.text('Dalje: odaberi grupe · PI 3. godina'));
    await tester.pumpAndSettle();
    expect(find.text('Moje grupe'), findsOneWidget);
    expect(prefs.getStringList('myGroups'), isNotEmpty);

    // Back arrow just closes the screen.
    await tester.tap(find.text('Promijeni'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('Moje grupe'), findsOneWidget);
  });

  testWidgets('a different study clears the old groups', (tester) async {
    // PI has a single Predavanja group (PI-PR), RI only RI-LV1 / RI-LV2.
    WeekSchedule onlyGroups(List<String> groups) => WeekSchedule(
      weekLabel: '4. nastavni tj.',
      lectures: [
        for (final lecture in dummyLectures)
          if (groups.contains(lecture.group)) lecture,
      ],
    );
    final riLab = dummyLectures.firstWhere((l) => l.group == 'PI-LV1');
    final prefs = await _startApp(
      tester,
      saved: _savedSetup,
      weekByStudy: {
        '3-59': onlyGroups(['PI-PR']),
        '3-60': WeekSchedule(
          weekLabel: '4. nastavni tj.',
          lectures: [
            for (final group in ['RI-LV1', 'RI-LV2'])
              Lecture(
                subject: riLab.subject,
                type: riLab.type,
                start: riLab.start,
                end: riLab.end,
                room: riLab.room,
                professor: riLab.professor,
                group: group,
                occurrence: riLab.occurrence,
                totalOccurrences: riLab.totalOccurrences,
              ),
          ],
        ),
      },
    );

    // Postavke -> Uredi once, so PI's groups are scanned and cached.
    await tester.tap(find.text('Postavke'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Uredi'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Promijeni'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sveučilišni prijediplomski'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('RI'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dalje: odaberi grupe · RI 3. godina'));
    await tester.pumpAndSettle();

    expect(find.text('Korak 3/3'), findsOneWidget);
    expect(find.text('PI-PR'), findsNothing);
    await tester.tap(find.text('Prikaži raspored'));
    await tester.pumpAndSettle();

    // Nothing from PI was carried over to RI.
    expect(prefs.getStringList('myGroups'), isEmpty);
  });

  testWidgets('Korak 2 back arrow goes back to Korak 1', (tester) async {
    await _startApp(tester, saved: {});
    await tester.tap(find.text('Započni'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sveučilišni prijediplomski'));
    await tester.pumpAndSettle();

    // Nothing picked yet -> plain, disabled button.
    expect(find.text('Dalje: odaberi grupe'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('Korak 1/3'), findsOneWidget);
  });

  testWidgets('Korak 3: no groups at all, continue without a group', (
    tester,
  ) async {
    final prefs = await _startApp(
      tester,
      // Study chosen, groups not yet -> Korak 3 opens.
      saved: {'studyCode': '3-59', 'studyName': 'PI 3. godina'},
      week: const WeekSchedule(lectures: []),
    );

    expect(find.text('Korak 3/3'), findsOneWidget);
    expect(
      find.text('Za ovaj studijski program nije pronađena niti jedna grupa'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.group_off_outlined), findsOneWidget);
    expect(find.text('Prikaži raspored'), findsNothing);

    await tester.tap(find.text('Nastavi bez grupe'));
    await tester.pumpAndSettle();

    expect(find.text('Moji termini'), findsOneWidget);
    expect(prefs.getStringList('myGroups'), isEmpty);
  });

  testWidgets('Korak 3: groups fade in from top to bottom', (tester) async {
    await _startApp(
      tester,
      saved: {'studyCode': '3-59', 'studyName': 'PI 3. godina'},
      settle: false,
    );

    double opacityOf(String label) => tester
        .widget<FadeTransition>(
          find
              .ancestor(
                of: find.text(label),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity
        .value;

    // Partway: Predavanja (top) is further along than Laboratorijske.
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      opacityOf('Predavanja'),
      greaterThan(opacityOf('Laboratorijske vježbe')),
    );

    await tester.pumpAndSettle();
    expect(opacityOf('Laboratorijske vježbe'), 1);
  });

  testWidgets('Korak 3: a type with one group starts selected', (tester) async {
    final prefs = await _startApp(
      tester,
      saved: {'studyCode': '3-59', 'studyName': 'PI 3. godina'},
      // Predavanja: only PI-PR. Laboratorijske: PI-LV1 and PI-LV2.
      week: WeekSchedule(
        lectures: [
          for (final lecture in dummyLectures)
            if (lecture.group == 'PI-PR' ||
                lecture.group == 'PI-LV1' ||
                lecture.group == 'PI-LV2')
              lecture,
        ],
      ),
    );

    await tester.tap(find.text('Prikaži raspored'));
    await tester.pumpAndSettle();

    // PI-PR was the only Predavanja group; LV had two, so none picked.
    expect(prefs.getStringList('myGroups'), ['PI-PR']);
  });

  testWidgets('new or changed class: blue dot until tapped', (tester) async {
    final av1 = dummyLectures.firstWhere((l) => l.group == 'PI-AV1');
    final prefs = await _startApp(
      tester,
      saved: _savedSetup,
      week: WeekSchedule(
        lectures: dummyLectures,
        weekLabel: '4. nastavni tj.',
        newIds: {av1.id},
      ),
    );
    final dot = find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.label == 'Novo',
    );
    expect(dot, findsOneWidget);

    await tester.tap(find.textContaining('PI-AV1'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(dot, findsNothing);
    expect(prefs.getStringList('seenLectures'), [av1.id]);
  });

  testWidgets('Postavke: turn on reminders and pick the minutes', (
    tester,
  ) async {
    final reminders = _FakeReminders();
    final prefs = await _startApp(
      tester,
      saved: _savedSetup,
      reminders: reminders,
    );
    await tester.tap(find.text('Postavke'));
    await tester.pumpAndSettle();
    expect(reminders.scheduled, isEmpty); // off by default

    await _scrollToSwitch(tester);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(prefs.getBool('remindersEnabled'), isTrue);
    // Monday's first class of mine: Baze podataka PI-PR at 8:15.
    expect(reminders.scheduled.first.title, 'Za 15 min: Baze podataka');
    expect(reminders.scheduled.first.at, DateTime(2026, 10, 19, 8));

    // The chips are at the bottom of Postavke: scroll them into view.
    await tester.ensureVisible(find.text('30 min'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('30 min'));
    await tester.pumpAndSettle();
    expect(reminders.scheduled.first.at, DateTime(2026, 10, 19, 7, 45));

    // Off again: everything is removed.
    await _scrollToSwitch(tester);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(reminders.scheduled, isEmpty);
  });

  testWidgets('Postavke: notifications refused, reminders stay off', (
    tester,
  ) async {
    final prefs = await _startApp(
      tester,
      saved: _savedSetup,
      reminders: _FakeReminders(allowed: false),
    );
    await tester.tap(find.text('Postavke'));
    await tester.pumpAndSettle();

    await _scrollToSwitch(tester);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(find.textContaining('nisu dopuštene'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    expect(prefs.getBool('remindersEnabled'), isNull);
  });

  testWidgets('pull down on Dan downloads the week again', (tester) async {
    final downloads = <DateTime>[];
    await _startApp(tester, saved: _savedSetup, downloads: downloads);

    await tester.fling(find.byType(ListView), const Offset(0, 300), 1000);
    await tester.pumpAndSettle();

    expect(downloads, [_monday]);
    expect(find.textContaining('PI-AV1'), findsOneWidget); // still shown
  });

  testWidgets('coming back to the app re-checks the week', (tester) async {
    final loads = <DateTime>[];
    await _startApp(tester, saved: _savedSetup, loads: loads);
    expect(loads, [_monday]);

    // The phone puts the app in the background, then brings it back –
    // step by step, as a real phone does.
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();

    expect(loads, [_monday, _monday]);
    expect(find.textContaining('PI-AV1'), findsOneWidget);
  });

  testWidgets('offline: shows the saved week with a note', (tester) async {
    await _startApp(
      tester,
      saved: _savedSetup,
      week: WeekSchedule(
        lectures: dummyLectures,
        weekLabel: '4. nastavni tj.',
        savedAt: DateTime(2026, 10, 18, 14, 20),
        isOffline: true,
      ),
    );

    expect(
      find.text('Bez interneta · spremljeno 18.10. u 14:20'),
      findsOneWidget,
    );
    expect(find.textContaining('PI-AV1'), findsOneWidget); // still shown
  });

  testWidgets('day without my classes shows the empty state', (tester) async {
    await _startApp(tester, saved: _savedSetup);

    await tester.tap(find.text('Sub'));
    await tester.pumpAndSettle();

    expect(find.text('Danas nema nastave'), findsOneWidget);
  });

  testWidgets('shows a retry button when the download fails', (tester) async {
    await _startApp(tester, saved: _savedSetup, offline: true);

    expect(find.text('Pokušaj ponovno'), findsOneWidget);
  });

  testWidgets('first launch: welcome, study, groups, then my classes', (
    tester,
  ) async {
    final prefs = await _startApp(tester, saved: {});

    // Početni zaslon
    expect(
      find.text('Neslužbena aplikacija, nije povezana s FERIT-om.'),
      findsOneWidget,
    );
    expect(find.text('Kriva zgrada'), findsOneWidget);
    expect(find.text('Trpimirova ili Kampus?'), findsOneWidget);
    await tester.tap(find.text('Započni'));
    await tester.pumpAndSettle();

    // Korak 1: vrsta studija
    expect(find.text('Korak 1/3'), findsOneWidget);
    await tester.tap(find.text('Sveučilišni prijediplomski'));
    await tester.pumpAndSettle();

    // Korak 2: program, year, smjer
    expect(find.text('Korak 2/3'), findsOneWidget);
    await tester.tap(find.text('3.'));
    await tester.pumpAndSettle(); // let the card grow to show Smjer
    await tester.tap(find.text('PI'));
    await tester.pump();
    await tester.tap(find.text('Dalje: odaberi grupe · PI 3. godina'));
    await tester.pumpAndSettle();

    // Korak 3: groups
    expect(find.text('Korak 3/3'), findsOneWidget);
    expect(find.text('Odaberi grupe'), findsOneWidget);
    expect(find.text('PI 3. godina'), findsOneWidget);
    await tester.tap(find.text('PI-AV2'));
    await tester.pump();
    await tester.tap(find.text('Prikaži raspored'));
    await tester.pumpAndSettle();

    // Moji termini, Monday
    expect(find.text('PI 3. godina'), findsOneWidget); // program chip
    expect(find.textContaining('PI-AV2'), findsOneWidget);
    expect(find.textContaining('PI-AV1'), findsNothing);
    expect(prefs.getString('studyCode'), '3-59');
    expect(prefs.getStringList('myGroups'), ['PI-AV2']);
  });
}
