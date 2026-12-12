# Kriva zgrada – project guide

What this app does, how it's built, and the concepts and patterns it uses.
File links point to where each idea lives in the code – open them while
reading.

---

## 1. Overview

Kriva zgrada is an unofficial Flutter app for students of FERIT Osijek. The
faculty publishes its schedule only as a large HTML page per study program,
with every group mixed together. The app downloads that page, parses it and
shows each student only the classes of their own groups. There's no login:
study and groups are picked once and saved on the phone.

- Data comes from **scraping public HTML** (there is no API), so the parser
  handles the site's quirks in one place.
- **Cache-first loading**: weeks are saved as JSON on the phone; FERIT is
  asked again only when a copy is older than 3 hours (past weeks never).
- **Riverpod** for state, with providers also used for **dependency
  injection**, which makes almost everything testable without the network.
- **Attendance** is stored on the phone too: each mark is a self-contained
  snapshot of its class, counted in 45-minute teaching hours.
- **Browse mode** shows another study's schedule through a separate
  provider, so nothing about *my* study (reminders, attendance) sees it.
- **120 automated tests**: parser, caching rules, date logic, attendance
  rules, layout algorithm and full widget tests of the screens.

---

## 2. Architecture

```
FERIT website (HTML)
      │  http GET                      lib/data/ferit_api.dart
      ▼
HTML string
      │  parse (package:html)          lib/data/schedule_parser.dart
      ▼
WeekSchedule(List<Lecture>)            lib/models/
      │  cache-first: phone or FERIT   lib/data/schedule_repository.dart
      │  saved as JSON files           lib/data/schedule_cache.dart
      ▼
scheduleProvider(monday)               lib/providers/schedule_provider.dart
      │  ref.watch
      ▼
Screens: filter by my groups, draw    lib/screens/, lib/widgets/
```

**Layers and their rule:**

| Folder | Holds | Depends on |
|---|---|---|
| [lib/models/](../lib/models/) | Plain data classes: `Lecture`, `WeekSchedule`, `StudyProgram`, `AttendanceRecord` | nothing |
| [lib/data/](../lib/data/) | Talking to the outside world: HTTP, parsing, files, notifications | models |
| [lib/utils/](../lib/utils/) | Pure helpers: dates, teaching hours, timeline column layout | models |
| [lib/providers/](../lib/providers/) | State and wiring (Riverpod) | data, models |
| [lib/screens/](../lib/screens/), [lib/widgets/](../lib/widgets/), [lib/theme/](../lib/theme/) | UI | providers, models |

Dependencies point **one way** (UI → providers → data → models). Models never
import Flutter; the parser never knows about screens. That's what lets each
layer be tested on its own.

**App flow:** first launch → Početni zaslon → Korak 1 (vrsta studija) →
Korak 2 (smjer, godina) → Korak 3 (grupe) → Moji termini. Later launches open
Moji termini directly. [main.dart](../lib/main.dart) picks the start screen
from what's saved (`studyProvider`, `myGroupsProvider`). The search button
next to the program chip opens browse mode: a quick dialog (or Korak 1 → 2
without Korak 3) → Svi termini of another study, until the ← button.

---

## 3. Dart concepts used

| Concept | What it is | Where |
|---|---|---|
| `Future`, `async`/`await` | A value that arrives later (a download, a file read). `await` waits without freezing the UI. | [ferit_api.dart](../lib/data/ferit_api.dart), [schedule_repository.dart](../lib/data/schedule_repository.dart) |
| `Stream`, `async*`/`yield` | Many values over time. Used to walk the semester week by week. | [semester_groups_provider.dart](../lib/providers/semester_groups_provider.dart) |
| Null safety (`?`, `!`, `??`, `?.`) | The compiler knows what can be `null`. `group` is `String?` because makeup classes have none. | [lecture.dart](../lib/models/lecture.dart) |
| Enums with fields | `LectureType.pr('PR', 'Predavanja')` – data attached to each value. | [lecture.dart](../lib/models/lecture.dart) |
| Extensions | Adding getters to a type you don't own: `type.background`, `type.labelColor`. | [lecture_type_colors.dart](../lib/theme/lecture_type_colors.dart) |
| Records | Small anonymous tuples: `(i, type)` in `types.indexed`; `(lecture, record)` rows; `(subject, type)` as a family key. | [groups_screen.dart](../lib/screens/groups_screen.dart), [attendance_subject_screen.dart](../lib/screens/attendance_subject_screen.dart) |
| Pattern matching, `switch` expressions, `if-case` | `if (lecture.group case final group?)`, `switch (semester) { AsyncData(:final value) when … }`, `switch (record?.status) { null => …, final status => … }` | [groups_screen.dart](../lib/screens/groups_screen.dart), [attendance_subject_screen.dart](../lib/screens/attendance_subject_screen.dart) |
| Sealed classes | A fixed set of subtypes the compiler can check. Riverpod's `AsyncValue` is `AsyncData` / `AsyncLoading` / `AsyncError`. | [groups_screen.dart](../lib/screens/groups_screen.dart) |
| `factory` constructors, `toJson`/`fromJson` | Turning objects into JSON-ready maps and back. | [week_schedule.dart](../lib/models/week_schedule.dart) |
| `abstract interface class` | A contract with no code; real and fake versions implement it. | [schedule_cache.dart](../lib/data/schedule_cache.dart), [reminder_service.dart](../lib/data/reminder_service.dart) |
| `late final` | Set once, on first use (e.g. an animation controller that needs `this`). | [groups_screen.dart](../lib/screens/groups_screen.dart) |
| Collection `if`/`for`, spread `...`, null-aware element `?x` | Building lists declaratively: `[if (isNew) dot, ?lecture.note]`. | everywhere |
| `copyWith` | Immutable objects: make a changed copy instead of mutating. | [week_schedule.dart](../lib/models/week_schedule.dart) |

---

## 4. Flutter concepts used

**Widgets and state**
- `StatelessWidget` vs `StatefulWidget`: state lives in a `State` object that
  survives rebuilds (selected chips in Korak 3, accordion in Korak 2).
- Lifecycle: `initState` (create once), `didUpdateWidget` (parent gave new
  values – used to pick the slide direction), `dispose` (clean up listeners
  and controllers). See [lectures_screen.dart](../lib/screens/lectures_screen.dart) `_SlideOnChange`.
- **Keys**: `ValueKey(day)` tells `AnimatedSwitcher` "this is a different
  child, animate". Same key = same widget, just updated.

**Layout**
- `Row`/`Column` with `Expanded` (take all free space) and `Flexible` (take
  up to its share). **Pitfall we hit:** `Flexible` + `Spacer` split free
  space in half, so the people icon sat in the middle of wide cards. Fix:
  `Expanded` for the left part, icon after it.
- `Stack` + `Positioned` for the timeline: each card's top is
  *minutes since 08:00 × 0.8 px*. Overlapping classes get columns from a
  small algorithm in [timeline_layout.dart](../lib/utils/timeline_layout.dart).
- `LayoutBuilder` to know the available size. Class cards use it to pick a
  layout from their **height**: full (time, subject, group · room), shorter
  (time + subject) or one line for a 30-min class (subject first, so the
  name is never the part that's cut off).
- `SafeArea` and `MediaQuery.paddingOf` for notches and the home indicator.
- `FittedBox(fit: BoxFit.scaleDown)` shrinks a label only when it doesn't
  fit (nav labels on narrow phones). **Pitfall we hit:** two buttons each
  with their own `FittedBox` shrink by different amounts, so "Odustani" and
  "Promijeni studij" looked like different sizes. Fix: measure the longest
  label once with a `TextPainter` and give both buttons that one font size
  ([change_study_warning.dart](../lib/widgets/change_study_warning.dart)).
- `foregroundDecoration` paints a border **on top** without moving content
  (also used so a half-filled attendance circle can't cover its outline).
- `CustomPainter` draws what widgets can't: the dashed "not marked" circle
  is ten short arcs ([attendance_subject_screen.dart](../lib/screens/attendance_subject_screen.dart)).
- `Visibility.maintain(visible: false)` keeps an invisible widget's size: the
  details dialog stacks an invisible "full" copy behind the real content so
  every dialog is the same size ([lecture_details_dialog.dart](../lib/widgets/lecture_details_dialog.dart)).

**Interaction and navigation**
- `GestureDetector` for taps and swipes (velocity threshold, so slow drags
  don't count). The **gesture arena** decides between vertical scroll and
  horizontal swipe.
- `Navigator.push`, `pop`, `popUntil(isFirst)` (closing Korak 1 + 2 together).
- `showDialog` for Detalji termina; `ScaffoldMessenger` for SnackBars.
- `IndexedStack` keeps all three tabs alive (Dan keeps its day and scroll).
- `RefreshIndicator` for pull-to-refresh; needs
  `AlwaysScrollableScrollPhysics` so short lists can be pulled.
- `AppLifecycleListener` to react when the app returns from the background.

**Animation**
- **Implicit** (just change a value): `AnimatedSize` (accordion, reminder
  chips), `AnimatedSwitcher` (day and week slides).
- **Explicit**: one `AnimationController` + an `Interval` per item = the
  **staggered** fade-in of group cards in Korak 3. Needs
  `SingleTickerProviderStateMixin` (`vsync: this`) and `dispose()`.

**Accessibility**
- Icons that carry meaning get a `semanticLabel` ("Moj termin", "Kolokvij",
  "Novo") so screen readers can say them.

---

## 5. Riverpod (state management)

**Provider types used**

| Type | Use here |
|---|---|
| `Provider` | Fixed values or objects: `clockProvider`, `scheduleCacheProvider`, `weekDownloaderProvider` |
| `NotifierProvider` | State with methods: `studyProvider`, `myGroupsProvider`, `selectedDayProvider` (`nextDay()`, `moveWeeks()`), `seenLecturesProvider`, `reminderSettingsProvider`, `attendanceProvider`, `browseStudyProvider` (`browse()`, `stop()`) |
| `FutureProvider` | One async result: `studyProgramsProvider`, `reminderSyncProvider` |
| `FutureProvider.family` | One result **per argument**: `scheduleProvider(monday)` – each week cached separately in memory; `browseScheduleProvider(monday)` for the browsed study; `unmarkedClassesProvider((subject, type))` |
| `StreamProvider` | Many results over time: `semesterGroupsProvider` |

**Key ideas**
- `ref.watch` (rebuild when it changes), `ref.read` (once, e.g. in a button
  handler), `ref.listen` (react without rebuilding – `HomeScreen` uses it to
  keep reminders in sync).
- **Derived state:** `selectedWeekProvider` = Monday of `selectedDayProvider`;
  picking another day in the same week doesn't change it, so nothing that
  watches it rebuilds.
- `AsyncValue` and `.when(loading:, error:, data:)` → every screen has
  loading, error (with "Pokušaj ponovno") and data states.
- **Refresh vs reload:** invalidating a provider you watch is a *refresh* and
  `.when` keeps old data visible; a dependency changing is a *reload* and
  shows a spinner. That's why Dan watches `scheduleProvider(monday)` directly.
- **Pitfall we hit:** while reloading, `.value` still holds the *previous*
  result. After a study change Korak 3 auto-selected the old study's groups.
  Fix: match `AsyncData(...)` instead of reading `.value`.
- `ref.invalidate` to force a re-check (retry button, app resume) – or to
  reset a notifier to its starting value: `backToMySchedule` invalidates
  `selectedDayProvider`, so it rebuilds as today.
- **Same loading, different inputs:** `scheduleProvider` and
  `browseScheduleProvider` share one function (`_loadStudyWeek`) but are
  separate families. The screen picks one (`shownWeekProvider`), while
  reminders and attendance only ever watch *my* study's provider.
- `retry: (_, _) => null` turns off Riverpod's automatic retries – be polite
  to FERIT.
- `ref.mounted` after an `await`: stop if the provider was disposed meanwhile.

**Providers as dependency injection**
`sharedPreferencesProvider`, `scheduleCacheProvider` and
`reminderServiceProvider` throw by default and are **overridden in
`main()`** with real objects. Tests override them with fakes. Same for
`clockProvider` / `todayProvider` (pretend it's Monday 19.10.2026 at 7:00).

---

## 6. Data, storage and networking

- **Scraping** with `package:http` + `package:html`, using CSS selectors
  (`div.blokovi`, `a#kalendar`, `a[href*="imenik-djelatnika"]`).
  Exact times come from the Google Calendar link's `dates=` (UTC) – more
  reliable than the visible text. See [schedule_parser.dart](../lib/data/schedule_parser.dart).
- **Defensive parsing:** a block missing its time or title is skipped, not a
  crash. The count can be on any line; notes come from an `<i>` tag.
- **Handle quirks at the edge:** TZK is labelled `…-LV1` but is for the
  whole year – the parser fixes that, the rest of the app never knows.
- **JSON + files:** one ~5 KB JSON file per study and week in the app's
  private folder (`path_provider`). Times saved in **UTC** so time zones and
  summer time don't break them.
- **shared_preferences** for small settings: study, groups (with the date
  each was added), reminder options, tapped "new" classes.
- **Old saved values keep working:** a "5 min" reminder from an older version
  falls back to 15; groups saved without a date get one once in `main()`.
- **Cache-first loading** ([schedule_repository.dart](../lib/data/schedule_repository.dart)):

  | Situation | Result |
  |---|---|
  | Saved < 3 h ago | from phone, no request |
  | Saved after the week ended | from phone forever |
  | Older / missing | download, save, show |
  | Download fails, copy exists | show copy + "Bez interneta" note |
  | Download fails, nothing saved | error + retry |

  Plus: refresh on app resume, pull-to-refresh (`forceDownload`), and old
  files deleted after a year.
- **Diffing:** each `Lecture.id` joins the fields that matter (not the
  count). Comparing a new download with the saved one gives new/changed
  classes → blue dot until tapped.
- **Politeness:** sequential requests, capped semester scan (max 24 weeks,
  stops at exam weeks), no automatic retries, gzip (~41 KB per page instead
  of 753 KB).

---

## 7. Attendance and browse mode (phase 8)

**Attendance** ([attendance.dart](../lib/models/attendance.dart),
[attendance_store.dart](../lib/data/attendance_store.dart),
[attendance_provider.dart](../lib/providers/attendance_provider.dart))
- **Teaching hours:** a class counts `floor(minutes / 45)` hours, at least 1
  ([teaching_hours.dart](../lib/utils/teaching_hours.dart)). 11:30–14:30 → 4.
  Croatian plurals (1 nastavni sat, 2–4 nastavna sata, 5+ nastavnih sati)
  are a small function with the 11–14 exception.
- **Statuses** prisutan / djelomično / odsutan count; *nije održano* and
  unmarked classes are left out of both numbers. Percentage = attended
  hours ÷ counted hours.
- **Snapshot records:** each mark stores everything about its class
  (subject, time, room, professor, count, note). The list screens and
  Detalji work from records alone – offline, or after FERIT removed the
  class. *Pattern:* store what you need to show later, not just an ID.
- **A key that survives changes:** study + subject + type + group + start.
  Not `Lecture.id`, because a room or note change must not detach a mark.
- **Group added dates:** a past class gets "?" only if it happened after its
  group was picked, so changing groups never creates false "?" marks.
- **Destructive action, confirmed:** changing study deletes all marks, so
  Postavke first shows a warning – and data is deleted only after the new
  study is really saved.
- Saved as one JSON file in the app support folder with an **atomic write**
  (write a temp file, then rename), so a crash mid-write can't corrupt it.

**Browse mode** ([browse_dialog.dart](../lib/widgets/browse_dialog.dart),
[schedule_provider.dart](../lib/providers/schedule_provider.dart))
- Browsing is **in-memory state only** (`browseStudyProvider`), never saved:
  after a restart it's always my own schedule.
- One flag (`browse: true`) reuses Korak 1 and 2 with another title and
  button; one shared function (`startBrowsing`) ends both the dialog and the
  full flow.
- While browsing, everything personal is switched off: attendance, blue
  dots, people icons, reminders.

**Reminders** ([reminders.dart](../lib/data/reminders.dart)): class reminders
and the 20:00 "Sutra: …" evening reminders (not on Saturday – no classes on
Sunday) are built as one list by a pure function, sorted, and cut to 60.

---

## 8. Platform and native

- **Plugins with native code** (`path_provider`, notifications) need a full
  stop and run – hot reload can't load them.
- **Notifications** ([reminder_service.dart](../lib/data/reminder_service.dart)):
  permission request (Android 13+, iOS), Android **channel**, scheduled with
  `zonedSchedule` at an exact UTC moment, *inexact* Android alarms (no special
  permission), iOS limit of 64 pending → we plan max 60.
- **Android setup:** core library desugaring in Gradle, boot receivers in the
  manifest (reminders survive a restart), `keep.xml` so release builds don't
  strip the notification icon.
- **Icons:** iOS needs a square without transparency; Android 8+ uses an
  **adaptive** icon (foreground + background, the phone cuts the shape);
  Android 13 **themed** icon is monochrome; notification icons are white
  silhouettes. Ours are **VectorDrawables** from the SVG.
  - In a one-colour icon, details must be **holes**, not another colour:
    windows, door and the pin's dot are extra subpaths with
    `fillType="evenOdd"`. **Pitfall we hit:** the same window listed twice
    made two holes that cancelled out, so it was filled again.
  - **Pitfall we hit:** `flutter_launcher_icons` fills transparent corners
    with white, not with `background_color_ios`, and QuickLook (`qlmanage`)
    paints them white too. Fix: render square PNGs; the phone rounds the
    launcher icon itself, and the in-app logo is rounded with `ClipRRect`.
- **App ID** `io.github.ivanodordan.krivazgrada` – can't change after
  release, and must not use someone else's domain. Changing it before
  release (it was `…mojraspored`) means the phone sees a *new* app; the
  old one's saved data doesn't carry over.
- **Renaming an app** touches more than you'd think: the launcher name
  (`android:label`, `CFBundleDisplayName`/`CFBundleName`), `MaterialApp.title`,
  the app ID (Gradle, Xcode, and the Kotlin package folder), and the Dart
  package name in `pubspec.yaml`, which every `package:` import uses.

---

## 9. Testing

**120 tests** in [test/](../test/). Run with `flutter test`.

| Kind | Example | Why |
|---|---|---|
| Unit – pure functions | `planReminders`, `layoutColumns`, `mondayOf`, `loadWeek` rules, teaching hours, attendance summaries | Fast, exact, no Flutter needed |
| Unit – parsing with real HTML | real FERIT blocks for kolokvij, makeup class, TZK | Catches site quirks |
| Unit – files | `FileScheduleCache` in a temporary folder | Real I/O, cleaned up after |
| Provider tests | `ProviderContainer` + overrides | State logic without UI |
| Widget tests | onboarding, swipes, dialogs, Postavke | The app as a user sees it |

**Techniques worth remembering**
- **Fakes through interfaces** (`MemoryScheduleCache`, `_FakeReminders`) and
  provider overrides – no network or real notifications in tests.
- **Inject time** (`clockProvider`, `now:` parameter) – test "4 hours later"
  without waiting.
- Phone-size test screen (`tester.view.physicalSize = Size(390, 844) * 3`),
  and a narrow 340 px one to catch overflows and wrapping labels.
- `tester.platformDispatcher.textScaleFactorTestValue` to test large and
  small system fonts.
- `pump` vs `pumpAndSettle`; `pump(Duration)` to stop mid-animation.
- `find.ancestor(...).first` (closest), `.hitTestable()` (only what you
  could tap), `ensureVisible` (scroll first), `tester.fling` (swipe).
- **Make a test fail first**: we checked the icon-position test and the
  warning-buttons test against the old buggy code to prove they catch the
  bug. (The buttons test first compared only `fontSize` – which was equal –
  and passed on the bug; comparing the *visible* text height fixed it.)
- **Gotchas we hit:** the test font makes every letter as wide as its size
  (text wraps earlier); `find.byType(Dialog)` is the whole screen, not the
  card; app lifecycle states must change one step at a time.

---

## 10. Patterns to reuse in the next project

1. **Layered folders** (models / data / providers / UI) with one-way
   dependencies.
2. **Interface + real + fake** for anything outside your code (files,
   network, notifications, clock).
3. **Providers as dependency injection**, overridden in `main()` and tests.
4. **Pure functions for decisions** (`loadWeek`, `planReminders`,
   `layoutColumns`) – the UI only calls them.
5. **Cache-first with freshness rules and an offline fallback.**
6. **Normalize external data at the edge** (parser), keep the app clean.
7. **Stable IDs + diffing** to detect changes.
8. **Every async screen has loading, error and empty states.**
9. **Extract a widget** when you'd write the same thing twice
   (`_SlideOnChange`, `_CountBlock`, `_CardAction`).
10. **Side-effect provider** listened to in a top widget
    (`reminderSyncProvider`) to keep something outside the app in sync.
11. **Create once, dispose always** for controllers, listeners, animations.
12. **Snapshot records** with a stable natural key for user data that must
    outlive the source it came from (attendance marks).
13. **Confirm destructive actions**, and delete only after the change is
    really saved.
14. **Pick a layout from the space you get** (`LayoutBuilder`), and measure
    text (`TextPainter`) when several widgets must share one size.

**New project checklist**
- [ ] Choose the app ID on day one (your own domain or `io.github.<user>`).
- [ ] Set up folders and a theme file with color tokens.
- [ ] Decide state management (Riverpod) and put external services behind
      interfaces from the start.
- [ ] Write the parser/API layer with tests against real samples.
- [ ] Add loading/error/empty states as you build each screen.
- [ ] Keep a brief like CLAUDE.md with decisions, and update it as you go.
- [ ] Commit after every working step.

---

## 11. Key decisions and trade-offs

| Decision | Why | Trade-off |
|---|---|---|
| No login | Simpler, private, nothing to store on a server | Choice lives only on one phone |
| Scrape HTML | No public API exists | Breaks if FERIT changes the page → parser isolated + tested |
| Riverpod | Testable, async-friendly, overrides for DI | Learning curve |
| Cache 3 h, past weeks forever | Fresh enough for makeup classes, polite to the server | Up to 3 h stale unless pulled to refresh |
| Scan the semester for groups | Some groups (KV) appear only late in the semester | ~17 requests once; sequential and capped |
| Group filter by **exact** label | `PI-LV1` must not match `PI-LV10` | — |
| Reminders scheduled locally | Reliable on both platforms, no server, works offline | Only this + next week; refreshed on each app start |
| No background change alerts | Complex, unreliable on iOS, little extra value | Changes seen only when the app is opened |
| Times stored in UTC | Correct across time zones and summer time | Convert to local for display |
| Inexact Android alarms | No special permission | May be a minute late |
| Attendance in 45-min hours, not classes | Matches how FERIT counts attendance | A partly attended class needs a stepper |
| Attendance on the phone only, no export | No server, no account; phone backups include it | Lost if the phone isn't backed up |
| Changing study deletes attendance | Marks of another study would be meaningless | Needs a warning dialog |
| Browse mode not saved | A restart always shows my own schedule | Browsing must be started again |

---

## 12. Known limitations

- Depends on FERIT's HTML structure staying similar.
- Reminders cover this and next week; opened rarely → they run out.
- Cancelled classes just disappear (no "Otkazano" card yet).
- No background checks for changes.
- Some phones (Xiaomi, Huawei) may block scheduled notifications.
- The 70 % attendance limit is fixed; it isn't set per subject.
- Attendance lives on one phone; a new phone gets it only through the
  phone's own backup.
