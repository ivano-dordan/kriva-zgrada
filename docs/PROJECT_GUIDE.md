# Moj raspored – project guide

What this app does, how it's built, the concepts and patterns it uses, and
how to talk about it in an interview. File links point to where each idea
lives in the code – open them while reading.

---

## 1. The app in 30 seconds

> "Moj raspored is an unofficial Flutter app for students of FERIT Osijek.
> The faculty publishes its schedule only as a big HTML page per study
> program, with every group mixed together. My app downloads that page,
> parses it, and shows each student only the classes of their own groups.
> There's no login: you pick your study and groups once and it's saved on
> the phone. It works offline, highlights new or changed classes, and can
> remind you before each class."

**The 2-minute version adds:**
- Data comes from **scraping public HTML** (there is no API), so the parser
  handles the site's quirks in one place.
- **Cache-first loading**: weeks are saved as JSON on the phone; FERIT is
  asked again only when a copy is older than 3 hours (past weeks never).
- **Riverpod** for state, with providers also used for **dependency
  injection**, which makes almost everything testable without the network.
- **73 automated tests**: parser, caching rules, date logic, layout
  algorithm and full widget tests of the screens.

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
| [lib/models/](../lib/models/) | Plain data classes: `Lecture`, `WeekSchedule`, `StudyProgram` | nothing |
| [lib/data/](../lib/data/) | Talking to the outside world: HTTP, parsing, files, notifications | models |
| [lib/utils/](../lib/utils/) | Pure helpers: dates, timeline column layout | models |
| [lib/providers/](../lib/providers/) | State and wiring (Riverpod) | data, models |
| [lib/screens/](../lib/screens/), [lib/widgets/](../lib/widgets/), [lib/theme/](../lib/theme/) | UI | providers, models |

Dependencies point **one way** (UI → providers → data → models). Models never
import Flutter; the parser never knows about screens. That's what lets each
layer be tested on its own.

**App flow:** first launch → Početni zaslon → Korak 1 (vrsta studija) →
Korak 2 (smjer, godina) → Korak 3 (grupe) → Moji termini. Later launches open
Moji termini directly. [main.dart](../lib/main.dart) picks the start screen
from what's saved (`studyProvider`, `myGroupsProvider`).

---

## 3. Dart concepts used

| Concept | What it is | Where |
|---|---|---|
| `Future`, `async`/`await` | A value that arrives later (a download, a file read). `await` waits without freezing the UI. | [ferit_api.dart](../lib/data/ferit_api.dart), [schedule_repository.dart](../lib/data/schedule_repository.dart) |
| `Stream`, `async*`/`yield` | Many values over time. Used to walk the semester week by week. | [semester_groups_provider.dart](../lib/providers/semester_groups_provider.dart) |
| Null safety (`?`, `!`, `??`, `?.`) | The compiler knows what can be `null`. `group` is `String?` because makeup classes have none. | [lecture.dart](../lib/models/lecture.dart) |
| Enums with fields | `LectureType.pr('PR', 'Predavanja')` – data attached to each value. | [lecture.dart](../lib/models/lecture.dart) |
| Extensions | Adding getters to a type you don't own: `type.background`, `type.labelColor`. | [lecture_type_colors.dart](../lib/theme/lecture_type_colors.dart) |
| Records | Small anonymous tuples: `(i, type)` in `types.indexed`. | [groups_screen.dart](../lib/screens/groups_screen.dart) |
| Pattern matching, `switch` expressions, `if-case` | `if (lecture.group case final group?)`, `switch (semester) { AsyncData(:final value) when … }` | [groups_screen.dart](../lib/screens/groups_screen.dart) |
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
- `LayoutBuilder` to know the available width; `SafeArea` and
  `MediaQuery.paddingOf` for notches and the home indicator.
- `foregroundDecoration` paints a border **on top** without moving content.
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
| `NotifierProvider` | State with methods: `studyProvider`, `myGroupsProvider`, `selectedDayProvider` (`nextDay()`, `moveWeeks()`), `seenLecturesProvider`, `reminderSettingsProvider` |
| `FutureProvider` | One async result: `studyProgramsProvider`, `reminderSyncProvider` |
| `FutureProvider.family` | One result **per argument**: `scheduleProvider(monday)` – each week cached separately in memory |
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
- `ref.invalidate` to force a re-check (retry button, app resume).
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
- **shared_preferences** for small settings: study, groups, reminder
  options, tapped "new" classes.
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

## 7. Platform and native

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
- **App ID** `io.github.ivanodordan.mojraspored` – can't change after
  release, and must not use someone else's domain.

---

## 8. Testing

**73 tests** in [test/](../test/). Run with `flutter test`.

| Kind | Example | Why |
|---|---|---|
| Unit – pure functions | `planReminders`, `layoutColumns`, `mondayOf`, `loadWeek` rules | Fast, exact, no Flutter needed |
| Unit – parsing with real HTML | real FERIT blocks for kolokvij, makeup class, TZK | Catches site quirks |
| Unit – files | `FileScheduleCache` in a temporary folder | Real I/O, cleaned up after |
| Provider tests | `ProviderContainer` + overrides | State logic without UI |
| Widget tests | onboarding, swipes, dialogs, Postavke | The app as a user sees it |

**Techniques worth remembering**
- **Fakes through interfaces** (`MemoryScheduleCache`, `_FakeReminders`) and
  provider overrides – no network or real notifications in tests.
- **Inject time** (`clockProvider`, `now:` parameter) – test "4 hours later"
  without waiting.
- Phone-size test screen (`tester.view.physicalSize = Size(390, 844) * 3`).
- `pump` vs `pumpAndSettle`; `pump(Duration)` to stop mid-animation.
- `find.ancestor(...).first` (closest), `.hitTestable()` (only what you
  could tap), `ensureVisible` (scroll first), `tester.fling` (swipe).
- **Make a test fail first**: we checked the icon-position test against the
  old buggy code to prove it catches the bug.
- **Gotchas we hit:** the test font makes every letter as wide as its size
  (text wraps earlier); `find.byType(Dialog)` is the whole screen, not the
  card; app lifecycle states must change one step at a time.

---

## 9. Patterns to reuse in the next project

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

## 10. Key decisions and trade-offs (good interview material)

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

---

## 11. Likely interview questions

**"Walk me through what happens when the app opens."**
`main()` loads `SharedPreferences` and the cache folder, overrides the
providers, starts old-file cleanup in the background. `MyApp` shows
onboarding or `HomeScreen` depending on what's saved. Dan watches
`scheduleProvider(monday)` → `loadWeek` reads the JSON file; if it's fresh,
it's shown immediately, otherwise it downloads, parses and saves. The screen
filters by my groups and lays out the timeline. Meanwhile
`reminderSyncProvider` reschedules notifications.

**"How do you handle no internet?"**
Cache-first: saved weeks show instantly; if a download fails, the last
saved copy is shown with a "Bez interneta · spremljeno …" note. Only with
nothing saved do you see an error with retry.

**"What happens if FERIT changes their website?"**
All HTML knowledge is in two parser files with tests built from real page
samples, so a change shows up as failing tests and is fixed in one place.
Bad blocks are skipped instead of crashing.

**"How do you detect changed classes?"**
Each class has an ID made of the fields that matter. A new download is
compared with the saved copy; IDs that weren't there before are new or
changed. Tapped IDs are remembered so the dot disappears.

**"Why Riverpod and not setState / Provider / Bloc?"**
`setState` is fine for local UI state (we use it for selected chips).
Shared, async state (schedule, settings) needed caching per week, loading
and error states, and easy test overrides – Riverpod's `FutureProvider.family`
and overrides give that with little code.

**"How did you test it?"**
Pure logic as unit tests, parsing with real HTML, file cache in a temp
folder, screens as widget tests with fakes injected through providers and a
fixed clock. 73 tests run in a few seconds.

**"What was the hardest bug?"**
Good examples: (1) old study's groups saved after changing study – caused
by `.value` keeping the previous result during reload; (2) the people icon
in the middle of wide cards – `Flexible` + `Spacer` splitting space;
(3) a test that always passed because `find.byType(Dialog)` measures the
whole screen.

**"How are you polite to the server you scrape?"**
Gzip, cache with freshness rules, past weeks never refetched, sequential
requests, capped semester scan, no automatic retries.

**"What would you improve next?"**
Show cancelled classes, Android background change alerts, a widget for the
home screen, and handling FERIT layout changes more gracefully.

---

## 12. Known limitations

- Depends on FERIT's HTML structure staying similar.
- Reminders cover this and next week; opened rarely → they run out.
- Cancelled classes just disappear (no "Otkazano" card yet).
- No background checks for changes.
- Some phones (Xiaomi, Huawei) may block scheduled notifications.
