# FERIT Raspored – project brief for Claude

## Who I am and how to help me
- 3rd-year undergraduate Computer Science student at FERIT Osijek (Programsko inženjerstvo, PI).
- Beginner in Flutter: I've finished CRUD and to-do apps from Maximilian Schwarzmüller's Udemy course.
- **Learning mode:** I want to understand what's happening, not just get code.
  - Before writing code, explain in a few sentences *what* we're doing and *why*.
  - Work in small steps. Each step must end with something I can run.
  - Explain new concepts (async/await, futures, parsing, state management) when they first appear.
  - Write the code into the files yourself (I prefer faster learning), then walk me through what you wrote and why. Don't make large silent changes across many files.
  - Point out when something is a common pattern I'll see again.
- I'll commit to Git after each working step.

## The app
- **Names:**
  - Home-screen / launcher name: **"Moj raspored"**. Set it in `android:label` (AndroidManifest.xml), `CFBundleDisplayName` (Info.plist), and `MaterialApp(title:)`.
  - In-app title on the welcome screen: **"Neslužbeni FERIT raspored"**.
  - Don't put "FERIT" in the launcher name or store title, and don't use FERIT's logo.
- **Publishing:** the application ID / bundle ID must not use FERIT's domain (no `hr.ferit…`). Use my own ID, e.g. `io.github.<my-github-username>.mojraspored`. It can't change after the first release.

An unofficial, better-designed schedule app for FERIT that shows each student **only their own classes**.

- Platform: Android/iOS only (Flutter web is not a goal – CORS would block reading FERIT's site).
- UI language: Croatian.
- App ID: `io.github.ivanodordan.mojraspored` on Android and iOS (GitHub user `ivano-dordan`; no separator because Android IDs can't have `-` and iOS IDs can't have `_`). Icon source: `assets/icon/schedule-app-icon.svg` (full navy `#12294D` square). iOS + pre-Android-8 icons come from its PNG render (`assets/icon/app_icon.png`, via `qlmanage`) with `flutter_launcher_icons` (steps in `pubspec.yaml`). Android 8+ adaptive icon (navy background + calendar foreground, scaled 72%), Android 13 themed icon and the notification icon (white calendar, tinted navy) are VectorDrawables written from the same SVG shapes: `res/drawable/ic_launcher_foreground.xml`, `ic_launcher_monochrome.xml`, `ic_notification.xml`, `mipmap-anydpi-v26/ic_launcher.xml`. The in-app logo (`AppLogo`) is still `assets/images/logo.png`.
- **No login.** The student picks study program → year → their groups once, and the choice is saved on the phone. There are no accounts and no guest mode. (AAI@EduHr login is out of scope; it would only be considered with FERIT's permission.)
- The app must clearly say it's unofficial: "Neslužbena aplikacija, nije povezana s FERIT-om."

## Data source
The schedule is public HTML on FERIT's site:

```
https://www.ferit.unios.hr/studenti/raspored-nastave-i-ispita/{YYYY-MM-DD}/{year}-{programId}
```

- `{YYYY-MM-DD}` – any date in the wanted week; the page shows that whole week (Mon–Sat).
- `{year}-{programId}` – e.g. `3-59` = Računarstvo 3.g. PI, `1-65` = IKT 1.g.
- The list of programs/years with their IDs is in the "ODABIR STUDIJA I GODINE" block on the same page (links ending in `/{date}/{year}-{id}#raspored`).

Each class block on the page contains:
- subject name, room (e.g. `K2-12`), and occurrence count like `(8/30)`
- type: `PR - predavanja`, `AV - auditorne vježbe`, `LV - laboratorijske vježbe`, `KV - konstrukcijske vježbe`, sometimes `Nepoznato` (e.g. *Nadoknada predavanja* = makeup class)
- time, e.g. `11:30 - 14:30`
- professor (link to imenik-djelatnika)
- group label in an "Otvori grupu PI-LV1" link (may be missing for makeup classes → `[nepoznata grupa]`)
- sometimes a note in an orange `<i>` inside the `<p>`, between the room and the count: `Matematika I <br> K2-1 <br><i>kontrolna zadaća</i>(18/30)` (also "Nadoknada predavanja", "Usmeni ispit", "Predavanje 1"…). The count may therefore be on any line of the `<p>`, or missing.
- a "Dodaj u google kalendar" link whose URL contains exact UTC start/end in `dates=20261020T121500Z%2F20261020T134500Z`

Be polite to FERIT's server: cache results locally, don't refetch on every screen change.

### Offline cache (phase 7)
Each downloaded week is saved as JSON (`{studyCode}_{YYYY-MM-DD}.json`, ~5 KB) in the app support folder (`path_provider`), via `ScheduleCache` (`FileScheduleCache` in the app, `MemoryScheduleCache` in tests). `loadWeek` decides: a saved copy is used without asking FERIT if it's under 3 hours old, or if it was saved after its week ended (past weeks never change). Otherwise the week is downloaded and saved. If the download fails, an older saved copy is shown with "Bez interneta · spremljeno 31.10. u 14:20" on the Dan screen; with nothing saved, the error with "Pokušaj ponovno" is shown. Refreshing: when the app comes back from the background, every week in memory re-checks the 3-hour rule the next time it's shown (old data stays visible meanwhile). Pull-to-refresh on Dan downloads the open week right away, ignoring the 3 hours; offline it keeps the saved copy. On every app start, saved weeks that started more than a year ago are deleted (in the background).

### Class reminders (phase 7)
Postavke card "Podsjetnici" (bell icon, switch on the right): off by default; turning it on asks for notification permission (if refused: SnackBar "Obavijesti nisu dopuštene. Uključi ih u postavkama telefona." and it stays off). When on, choice chips 5 / 15 / 30 min (default 15). Saved in `shared_preferences` (`remindersEnabled`, `reminderMinutes`). Whenever settings, my groups or this/next week's schedule change (and on every app start), all reminders are replaced: one per my class in this and next week that's still ahead, max 60 (iOS keeps 64), title "Za 15 min: Programiranje I", body "Laboratorijske vježbe · K3-12 · 09:30–11:00 · note". `flutter_local_notifications` with inexact Android alarms (no exact-alarm permission; may be a minute late), Android channel "Podsjetnici na nastavu", icon `res/drawable/ic_notification.xml` (kept via `res/raw/keep.xml`). Change alerts (background checks) were considered and skipped: complex, unreliable on iOS, and the blue dots + refresh cover most of it.

### New / changed classes (phase 7)
A card gets a 7 px blue (`#1F4FD8`) dot before its time when the class is new or changed since an earlier download of that week, or is a makeup class (note contains "nadoknad"). The dot stays until the card is tapped once; tapped ids are saved in `shared_preferences` (`seenLectures`, entries older than 120 days dropped). "Changed" = a different `Lecture.id` (subject, type, start, end, room, professor, group, note – not the count). The first download of a week marks nothing. Cancelled classes aren't shown yet.

### Group filtering
Filter by **exact group label**, never by prefix. Labels seen for Računarstvo 3.g. PI (week of 19.10.2026):
`PI-PR, PI-PR1, PI-PR2, PI-AV, PI-AV1, PI-AV2, PI-LV1…PI-LV5` (KV groups appear in other weeks).

My groups: `PI-PR`, `PI-PR1`, `PI-AV`, `PI-AV1`, `PI-LV1`, `PI-KV1` (`PI-PR1`/`PI-AV1` are Engleski jezik II).
Classes with no group label should show for everyone in the program (marked as "unknown group").
TZK (subject starts with "Tjelesna", e.g. "Tjelesna i zdravstvena kultura I", "Tjelesna kultura III") is one class for the whole year, but FERIT always labels it `…-LV1`: the parser drops that label and marks it `isForWholeYear`, so it shows for everyone as "Cijela godina" and adds no LV1 chip in Korak 3. FERIT's type (LV) is kept.

## Design (from Claude Design canvas "FERIT Raspored – App Design")
Phone frame 390×844. Font: **Inter** (400/500/600/700).

**Visual reference:** screenshots of every screen are in `design/` (780×1688 = 2× the phone frame, so halve pixel measurements). Look at the matching screenshot before building or changing a screen. Where this brief and a screenshot disagree, the decisions written in this brief win (they're newer).

### Colors
| Token | Hex | Use |
|---|---|---|
| navy | `#0F2A5C` | header background, primary text on white |
| navyLight | `#1B3F85` | chips, day buttons, segmented control bg |
| logoNavy | `#12294D` | app icon background |
| primary | `#1F4FD8` | main buttons, selected calendar day |
| primarySoft | `#E5ECFD` | selected states, active nav pill |
| bg | `#F4F6FA` | screen background |
| text | `#0F1B33` | body text |
| textMuted | `#52607A` | secondary text |
| border | `#CBD4E4` / `#DDE3EE` | outlines, timeline lines |
| onNavyMuted | `#C9D6F2` | secondary text on navy (step counter, disclaimer) |
| weekHighlight | `#DCE6FD` | other days of the selected week in Kalendar |
| accentYellow | `#FFB224` | logo accents |
| accentBlue | `#6CB6FF` | logo accents |

Class-type colors (card background / label color):
- PR (lecture): `#DDF4EA` / `#0B5A3E` (green)
- LV (lab): `#FFE0D2` / `#8F3208` (orange)
- KV (construction exercises): `#FFF0B3` / `#6B4E00` (yellow)
- AV (auditory exercises): `#E0E9FF` / `#1A45B8` (blue)

### App flow
First launch: **Početni zaslon → Korak 1 (vrsta studija) → Korak 2 (smjer i godina) → Korak 3 (grupe) → Moji termini.**
Later launches open straight into **Moji termini** with the saved choice. The onboarding screens come back only from Postavke ("Promijeni").

### Screens
1. **Početni zaslon (welcome):** logo (96 px), title "Neslužbeni FERIT raspored", subtitle "Odaberi studij i grupe jednom i odmah vidi samo svoje termine." Navy curved bottom half with a graduation-cap icon, one white button **"Započni"**, and the small disclaimer "Neslužbena aplikacija, nije povezana s FERIT-om." Shown only on first launch.
2. **Korak 1/3 – Vrsta studija:** navy header "Odaberi studij" + "Korak 1/3". Title "Vrsta studija", hint *Odaberi vrstu studija, a u idućem koraku smjer i godinu.* Big white cards with ›: Sveučilišni prijediplomski, Stručni prijediplomski, Sveučilišni diplomski, Razlikovne obveze (only categories FERIT currently lists). Tap → Korak 2 for that category.
3. **Korak 2/3 – Smjer i godina:** header "Odaberi studij" + "Korak 2/3" with a back arrow in place of the logo (back to Korak 1; changed from the canvas, which had a "‹ Vrsta studija" link). Category as title, then that category's programs as accordion cards (one open; open = blue outline). An open card shows **Godina** boxes (1. / 2. / 3.) and **Smjer** boxes (e.g. IKT / ET) – equal width, as many per row as options, max 3. Old programs FERIT hides (`display:none`) are not listed. Button **"Dalje: odaberi grupe · IKT 1. godina"** (plain "Dalje: odaberi grupe", disabled, until chosen); saving closes Korak 1 and 2 together. The boxes map to a `{year}-{programId}` from the "ODABIR STUDIJA I GODINE" list. Opened from Postavke/the program chip, the saved study is pre-selected and its card open. Pushed onboarding screens (Korak 1 and 2) show a back arrow in place of the logo, since they have no AppBar.
4. **Korak 3/3 – Odaberi grupe:** header shows the chosen program (e.g. "IKT 1. godina") and "Korak 3/3". Helper text: *Označi grupe u kojima si. Samo će se ti termini prikazivati u "Moji termini".* Groups are listed in sections by type: **Predavanja** (PR…), **Auditorne vježbe** (AV…), **Laboratorijske vježbe** (LV…), **Konstrukcijske vježbe** (KV…). Each group is a toggle chip outlined in its type color (e.g. LV chips `#8F3208`). The list is built from group labels found in the schedule, not hardcoded: starting from this week, the app downloads the semester's weeks one at a time (back and forward until an exam week, `N. ispitni tj.`; max 24), with a big centered spinner "Tražim grupe…" / "Pregledavam sve tjedne semestra." (no count); when the scan ends, the helper text and type cards fade in and slide up one after another, top to bottom (staggered, 350 ms each, 90 ms apart), and "Prikaži raspored" is disabled until then. Saving keeps only groups the scan found; changing study clears the saved groups. Outside a teaching week only this week's groups are used. A type with a single group is pre-selected on a fresh choice (after the scan finishes). After the scan, "Prikaži raspored" works with no groups selected. If the whole semester has no group labels (e.g. Računarstvo – Vinkovci), Korak 3 shows only a centered 88 px `#E5ECFD` circle with a crossed people icon (`Icons.group_off_outlined`, `#1A45B8`) and "Za ovaj studijski program nije pronađena niti jedna grupa", and the button reads **"Nastavi bez grupe"** (`design/4b · Korak 3 bez grupa.png`). Bottom button: **"Prikaži raspored"**.
5. **Moji termini (day view, main screen):** navy header with logo and program chip (tap → change study), segmented control "Moji termini / Svi termini", day buttons Pon–Sub with dates. Body: date (e.g. "Četvrtak, 22. listopada") on the left and "N. nastavni tj." on the right in one row, then a vertical timeline from 08:00 to at least 16:00, always one hour past the last class (48 px per hour; a card's top = minutes since 08:00 × 0.8) with class cards colored by type, showing time, subject, and "group · room". Only my groups are shown. Swiping the timeline goes to the next/previous day, skipping Sunday (Sat → next Mon, Mon → previous Sat), so it also changes the week; the new day slides in from that side (also after tapping a day button). Swiping the day buttons moves a whole week, same weekday. Whenever the week changes (any way), the old row of day buttons slides fully off screen and the new one slides in from the side it comes from. A swipe needs > 300 px/s, so slow drags and vertical scrolling don't trigger it.
6. **Svi termini:** same layout, but shows every class for the program. Overlapping classes go side by side in columns (50% / 50%). My classes (incl. classes for everyone) get a 16 px people icon (`Icons.people_outline`, same as "Moje grupe" in Postavke) at the right end of the time row, in the type's label color; no border and no caption (see `design/6 · Svi termini.png`). Moji termini shows no icons.
7. **Kalendar:** month grid (Pon–Ned), selected day `#1F4FD8`, rest of its week `#DCE6FD`, days outside the month muted. Title is just the month ("Listopad 2026.", no "· odaberi dan ili cijeli tjedan"). Above the button: "Zimski semestar" / "Ljetni semestar" from the selected day, no dates (changed from the canvas: too long). Button "Prikaži tjedan 19. – 24. 10." jumps to that week. Tapping a day only selects it in the calendar (no download); the button sets the day in Dan and switches to the Dan tab. ‹ › arrows next to the month title change month (added; not in the canvas).
8. **Postavke (settings):** white rounded cards with soft shadows. **"Moj studij"** card: light-blue icon tile (graduation cap), "Promijeni ›" (reopens Korak 1), study name large and bold (e.g. "IKT 1. godina"), full program name below ("Sveučilišni prijediplomski studij Elektrotehnika i informacijska tehnologija"). **"Moje grupe"** card: people icon, "Uredi ›" (reopens Korak 3), groups as chips in their class-type colors (PR, AV, LV, KV order), hint *Samo ti termini prikazuju se u "Moji termini".* Footer: "Neslužbena aplikacija · podaci s ferit.unios.hr". No login and no logout.
9. **Detalji termina (dialog over day view):** dark scrim; a card in the class-type background color with a close button (44 px), type badge (e.g. "LV · Laboratorijske vježbe"), subject, time (large, in the type's label color), date, room, professor, group, and "Termin u semestru" with count "5/15" and a progress bar. No Google Calendar button in the current design.
10. **Dan bez nastave (empty state):** when a day has no classes for my groups: "Danas nema nastave" / "Slobodan dan za tvoje grupe. Uživaj u pauzi."

Consistency: every header's first row is at least 48 px (the program chip's height; the chip is exactly 48 px with text scaling capped at 1.15), so Dan, Kalendar and Postavke headers and the 46 px logo line up. The Postavke title is 24 px like "Odaberi studij". Every Detalji dialog is as big as a full one (professor + "Termin u semestru"). The info rows always start at the top; the bottom slot (count, or the Napomena box in its place when there's no count, or both) sits at the bottom, with any free space in between. Onboarding and dialog text is a bit smaller than the canvas (Korak 1 title 24, cards 16; Korak 2 title 20, boxes 44 px with 16 px text; dialog subject 20, time 24).

Kolokvij / kontrolna zadaća (`design/12 · Kontrolna zadaća.png`): a class whose note mentions kolokvij, kontrolna, ispit or usmeni gets a 2 px `#FFB224` border (painted on top, content doesn't move) and a 14 px yellow pen (`Icons.edit_outlined`) after the time; its day button gets the same border, counting only the classes shown in the current mode. Any note appears in Detalji as a "Napomena" box (white 60 %, rounded 16, note icon + label in the type color, text centered, first letter capitalized; `design/9 · Detalji termina.png`).

Also needed in code (not drawn): loading and error states (e.g. no internet → show the cached schedule with a note).

Bottom nav: floating white pill (64 px tall, 14 px from the bottom, shadow) with 3 items: **Dan**, **Kalendar**, **Postavke** (sliders icon). Active item = `#E5ECFD` pill with `#1A45B8` bold text.

## Planned phases
1. `Lecture` model + hardcoded data in a simple list
2. Download one real page with `http`
3. Parse HTML into `Lecture` objects with `html`
4. State management (Riverpod) with loading/error states
5. Onboarding (Započni → Korak 1 vrsta studija → Korak 2 smjer → Korak 3 grupe) + local storage (`shared_preferences`); skip onboarding when a choice is saved
6. Real UI from the design (Dan, Svi termini, Kalendar, Postavke, Detalji, empty state)
7. Extras: offline cache, notifications, highlighting changes/makeup classes – **done** (offline cache + refresh, blue dot for new/changed/makeup classes, class reminders, cache cleanup, app icon and name). The app is feature-complete for now.
