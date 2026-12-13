# Kriva zgrada

*Trpimirova ili Kampus?*

**An unofficial schedule app for students of FERIT Osijek that shows each
student only their own classes.**

> Neslužbena aplikacija, nije povezana s FERIT-om. Podaci s
> [ferit.unios.hr](https://www.ferit.unios.hr/studenti/raspored-nastave-i-ispita).
>
> *Unofficial app, not affiliated with FERIT. Schedule data comes from the
> faculty's public website.*

FERIT publishes its timetable as one large web page per study program, with
every group's classes mixed together. Kriva zgrada downloads that page, finds
your groups and shows a clean daily timeline of just your classes – with
offline support, highlighted changes, class reminders and attendance tracking.

Built with **Flutter** for Android and iOS. UI in Croatian.

## Screens

<table>
<tr><td align="center"><img src="design/09%20%C2%B7%20Moji%20termini%20pro%C5%A1li%20dan.png" width="220" alt="Moji termini"><br><sub>Moji termini</sub></td><td align="center"><img src="design/08%20%C2%B7%20Svi%20termini.png" width="220" alt="Svi termini"><br><sub>Svi termini</sub></td><td align="center"><img src="design/20%20%C2%B7%20Detalji%20termina%20napomena%20i%20prisutnost.png" width="220" alt="Detalji termina"><br><sub>Detalji termina</sub></td></tr>
<tr><td align="center"><img src="design/21%20%C2%B7%20Postavke.png" width="220" alt="Postavke"><br><sub>Postavke</sub></td><td align="center"><img src="design/22%20%C2%B7%20Prisutnost%20cijeli%20popis.png" width="220" alt="Prisutnost"><br><sub>Prisutnost</sub></td><td align="center"><img src="design/23%20%C2%B7%20Prisutnost%20jedan%20predmet.png" width="220" alt="Prisutnost – predmet"><br><sub>Prisutnost – predmet</sub></td></tr>
<tr><td align="center"><img src="design/12%20%C2%B7%20Kalendar.png" width="220" alt="Kalendar"><br><sub>Kalendar</sub></td><td align="center"><img src="design/15%20%C2%B7%20Brza%20promjena%20studija.png" width="220" alt="Pregledaj drugi studij"><br><sub>Pregledaj drugi studij</sub></td><td align="center"><img src="design/14%20%C2%B7%20Pregled%20drugog%20studija.png" width="220" alt="Pregled drugog studija"><br><sub>Pregled drugog studija</sub></td></tr>
<tr><td align="center"><img src="design/01%20%C2%B7%20Po%C4%8Detni%20zaslon.png" width="220" alt="Početni zaslon"><br><sub>Početni zaslon</sub></td><td align="center"><img src="design/03%20%C2%B7%20Korak%202%20sveu%C4%8Dili%C5%A1ni%20prijediplomski.png" width="220" alt="Odabir studija"><br><sub>Odabir studija</sub></td><td align="center"><img src="design/05%20%C2%B7%20Korak%203%20grupe.png" width="220" alt="Odabir grupa"><br><sub>Odabir grupa</sub></td></tr>
</table>

<sub>Screenshots from the app on an iPhone.</sub>

## Features

- **Only your classes.** Pick your study, year and groups once – no account,
  no login. Groups are found by scanning the whole semester, so groups that
  start later (e.g. construction exercises) aren't missed.
- **Day timeline** from 08:00 with color-coded class types (lectures,
  auditory, lab and construction exercises). Overlapping classes sit side by
  side; even a 30-minute class shows its name. Swipe for the next day; swipe
  the day buttons for the next week.
- **All classes** view, with your own classes marked.
- **Class details:** room, professor, group, which session of the semester
  it is (e.g. 5/15) and FERIT's notes.
- **Attendance (Prisutnost).** Mark each class as attended, absent, partly
  attended or not held. It's counted in 45-minute teaching hours, per
  subject and class type, with a warning below 70 %. Past unmarked
  classes get a "?" on the day view.
- **Browse another study** – see any program's schedule without changing
  your own choice.
- **Kolokvij / exam days** highlighted in yellow.
- **New, changed and makeup classes** get a blue dot until you open them.
- **Works offline.** Weeks are saved on the phone; without internet the
  last saved copy is shown. Pull down to refresh.
- **Reminders** 15 min, 30 min or 1 h before each of your classes, and every
  evening at 20:00 a note about tomorrow's first class (or that you have
  none).
- **Calendar** to jump to any week, with the semester shown.

## How it works

```
FERIT web page (HTML)
   → download (http)            lib/data/ferit_api.dart
   → parse into classes         lib/data/schedule_parser.dart
   → save / load on the phone   lib/data/schedule_repository.dart, schedule_cache.dart
   → state (Riverpod)           lib/providers/
   → screens                    lib/screens/, lib/widgets/
```

- **Scraping** with `http` + `html`; all knowledge of FERIT's page lives in
  the parser, tested against real page samples.
- **Cache-first:** a saved week is reused for 3 hours (past weeks forever),
  so the faculty's server is asked as little as possible.
- **Riverpod** for state, also used to inject real or fake services
  (files, network, notifications, clock), which keeps everything testable.
- **Attendance stays on the phone** as JSON. Each mark is a full snapshot of
  its class, so the history still works offline or after FERIT changes the
  page.
- **Tests:** 120 unit and widget tests (`flutter test`).

A detailed walkthrough of the architecture, concepts and decisions is in
[docs/PROJECT_GUIDE.md](docs/PROJECT_GUIDE.md).

## Tech

Flutter 3.47 · Dart 3.13 · flutter_riverpod · http · html ·
shared_preferences · path_provider · flutter_local_notifications ·
google_fonts (Inter)

## Running it

```bash
flutter pub get
flutter run          # on an Android or iOS device / emulator
flutter test
```

The app reads FERIT's site directly, so it runs on phones only – in a
browser (Flutter web) the site would be blocked by CORS.

## Status

Feature-complete as a student project. Possible next steps: showing
cancelled classes, background change alerts on Android, a home-screen widget,
a configurable attendance limit.

## Author

Ivano Đordan – student of Software Engineering (Programsko inženjerstvo)
at FERIT Osijek.
