# Kriva zgrada – project brief for Claude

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
  - App name (launcher, store, everywhere): **"Kriva zgrada"** (was "Moj raspored" until 12.12.2026). Set it in `android:label` (AndroidManifest.xml), `CFBundleDisplayName` (Info.plist), and `MaterialApp(title:)`.
  - Welcome screen: title **"Kriva zgrada"**, tagline **"Trpimirova ili Kampus?"** below it.
  - Don't put "FERIT" in the launcher name or store title, and don't use FERIT's logo.
- **Publishing:** the application ID / bundle ID must not use FERIT's domain (no `hr.ferit…`). Use my own ID, e.g. `io.github.<my-github-username>.krivazgrada`. It can't change after the first release.

An unofficial, better-designed schedule app for FERIT that shows each student **only their own classes**.

- Platform: Android/iOS only (Flutter web is not a goal – CORS would block reading FERIT's site).
- Portrait only (no landscape): `SystemChrome.setPreferredOrientations` in `main()`, `android:screenOrientation="portrait"` in AndroidManifest.xml, and portrait-only `UISupportedInterfaceOrientations` (+ `~ipad`, with `UIRequiresFullScreen`) in Info.plist.
- UI language: Croatian.
- App ID: `io.github.ivanodordan.krivazgrada` on Android and iOS (was `…mojraspored` before the first release; GitHub user `ivano-dordan`; no separator because Android IDs can't have `-` and iOS IDs can't have `_`). Dart package: `kriva_zgrada`. Icon source: `assets/icon/kriva-zgrada-icon.svg` (tilted white building + yellow `#FFB224` pin on navy `#12294D`, rounded corners `rx=112`). iOS + pre-Android-8 icons come from its PNG render with the corners squared (`assets/icon/app_icon.png`, via `qlmanage`) with `flutter_launcher_icons`; the in-app logo (`AppLogo`, `assets/images/logo.png`) is the same square render at 720 px, rounded in Flutter with `ClipRRect` (radius = size × 112/512), because qlmanage paints transparent corners white (steps in `pubspec.yaml`). Android 8+ adaptive icon (`#12294D` background + the drawing, scaled 72% and centred), Android 13 themed icon and the notification icon (white building + pin with windows, door and the pin's dot as `evenOdd` holes, tinted `#12294D`) are VectorDrawables from the same SVG shapes: `res/drawable/ic_launcher_foreground.xml`, `ic_launcher_monochrome.xml`, `ic_notification.xml`, `mipmap-anydpi-v26/ic_launcher.xml`. The old calendar icon (`schedule-app-icon.svg`) is no longer used.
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
Postavke card "Podsjetnici" (bell icon, switch on the right): off by default; turning it on asks for notification permission (if refused: SnackBar "Obavijesti nisu dopuštene. Uključi ih u postavkama telefona." and it stays off). When on, choice chips 15 min / 30 min / 1 h (default 15; a saved 5 from an older version falls back to 15). Saved in `shared_preferences` (`remindersEnabled`, `reminderMinutes`). Whenever settings, my groups or this/next week's schedule change (and on every app start), all reminders are replaced: one per my class in this and next week that's still ahead, max 60 (iOS keeps 64), title "Za 15 min: Programiranje I" (or "Za 1 h: …"), body "Laboratorijske vježbe · K3-12 · 09:30–11:00 · note". Also, with no extra switch, **every evening at 20:00** (except Saturday – there are no classes on Sunday) about the next day (for the days of this and next week, whose schedule is known): "Sutra: Baze podataka u 08:15" + the same details, or "Sutra nemaš nastave" / "Slobodan dan za tvoje grupe." Class and evening reminders are merged, sorted by time, and the first 60 kept. The Postavke text: "Obavijest 15 min prije svakog tvog termina i svaku večer u 20 h za sutra." `flutter_local_notifications` with inexact Android alarms (no exact-alarm permission; may be a minute late), Android channel "Podsjetnici na nastavu", icon `res/drawable/ic_notification.xml` (kept via `res/raw/keep.xml`). Change alerts (background checks) were considered and skipped: complex, unreliable on iOS, and the blue dots + refresh cover most of it.

### New / changed classes (phase 7)
A card gets a 7 px blue (`#1F4FD8`) dot before its time when the class is new or changed since an earlier download of that week, or is a makeup class (note contains "nadoknad"). The dot stays until the card is tapped once; tapped ids are saved in `shared_preferences` (`seenLectures`, entries older than 120 days dropped). "Changed" = a different `Lecture.id` (subject, type, start, end, room, professor, group, note – not the count). The first download of a week marks nothing. Cancelled classes aren't shown yet.

### Attendance – Prisutnost (phase 8, done)
Design: `design/16`–`23` (Detalji states, Postavke, full list, one subject), `design/09` (marks on a past day), `design/24` (warning).

**Counting in teaching hours (nastavni sati, 45 min each):**
- A class's hours = `floor(duration in minutes / 45)`, minimum 1. FERIT's blocks contain 15-min breaks, so this gives 08:00–09:30 → 2, 11:30–14:30 → 4, 09:45–13:00 → 4.
- Everything is counted in hours, not in classes: "24/32" means 24 of 32 hours attended.
- Detalji does **not** show a class's hours (the line in the mockups is a design mistake). Hours appear only in the attendance UI (stepper, totals). Use correct Croatian plurals: 1 nastavni sat, 2–4 nastavna sata, 5+ nastavnih sati (…1 except …11 singular, …2–4 except …12–14 paucal).

**Statuses:**
| Status | Attended hours | Counts in the total? |
|---|---|---|
| `prisutan` | all (e.g. 4/4) | yes |
| `djelomicno` (partly there) | chosen 1 … total−1 (e.g. 2/4) | yes |
| `odsutan` | 0 | yes |
| `nijeOdrzano` (class didn't happen) | – | **no**, excluded from both numbers |
| unmarked (past class) | – | no; shown as "Nije označeno" / "?" |

- Percentage = attended hours ÷ counted hours (prisutan + djelomično + odsutan only). The design mockup's numbers aren't a reliable example of this rule.
- There's no "opravdano" status (removed).

**Storage:**
- **No login, no backup/export feature** (removed). Records are stored locally as JSON in the app support folder (`path_provider`, NOT the cache folder). Android Auto Backup and iCloud device backups include them automatically; that's enough.
- Each record is **self-contained** (a snapshot): `studyCode`, `subject`, `type`, `group`, `start`, `end`, `room`, `status`, `attendedHours`, `totalHours`, plus `professor`, `occurrence`, `totalOccurrences` and `note` (so Detalji opened from the attendance screens is complete, even offline or after FERIT removed the class; missing in marks saved before they were added → shown without them). The full list and the subject screen can then be shown from records alone.
- Attendance key = `studyCode + subject + type + group + start`. **Not** `Lecture.id`, because a room, professor or note change must not detach a mark.
- **Changing MY study deletes all attendance data.** In Postavke, tapping change study first shows the warning dialog (`design/24`): dark scrim, white card, red warning circle (`#FDECEA` / `#B3261E` triangle), "Promijeniti studij?", "Promjenom studija izgubit ćeš sve podatke o prisutnosti. Ovu radnju nije moguće poništiti.", buttons "Odustani" (outlined) and "Promijeni studij" (filled `#B3261E`). Data is deleted only after the new study is actually saved; cancelling anywhere in Korak 1–3 keeps everything. If there are no records, skip the dialog. Browsing never touches attendance data. Picking the same study again keeps everything. (Until the program chip in the header becomes a plain label in the browse step, tapping it shows the same warning; both go through `openStudyChange`.)
- **Changing groups keeps all attendance data** (no warning dialog, nothing deleted):
  - Records of a removed group (e.g. old PI-LV2 after switching to PI-LV1) stay and keep counting. The overview groups by subject + type, not by group, so old and new labs add up together.
  - **Each group stores the date it was added** (in `shared_preferences`, next to the group). A past class gets "?" in Moji termini or "Nije označeno" in the subject screen only if it happened **on or after** its group's added date. Earlier unmarked classes of that group are ignored (not listed, not counted), so switching groups creates no false "?" marks or duplicate-looking rows.
  - Stored as `groupAddedDates` = ["PI-LV1=2026-11-09", …]. Groups saved by an older app version (no date) get the day this version first runs, filled in once in `main()`.
  - Every group counts as added on the **day it was saved**, also in onboarding and after a study change. So attendance tracking starts the day the student first picks their study and groups: earlier classes get no "?" and aren't listed as "Nije označeno" or counted. They can still be marked by opening their Detalji (e.g. via Kalendar); a marked class always counts.
  - The subject screen shows the group on every row ("Pon, 19.10. · PI-LV2"), so entries from an old group are clear.

**Marking in Detalji termina** (only my study, only after the class has started; never in browse mode):
- Section "Prisutnost" (checklist icon + label in the type's label color) at the bottom of the dialog, below "Termin u semestru" and Napomena.
- Three equal buttons, min 60 px tall, icon above text: **"Prisutan"** (check, `#0B5A3E`), **"Odsutan"** (x, `#C9382E`), **"Nije održano"** (dash, `#66738C`). Unselected = white with a 1.5 px border and text in that color; selected = filled with that color, white icon and text. Tapping a selected button again unmarks it.
- Under the buttons, an underlined text button in the type's label color: **"Bio sam samo dio termina"**, shown only once the class is marked **Prisutan** (or already *djelomično*, to adjust it) – hidden while unmarked, Odsutan or Nije održano (as in `design/16` vs `17`). It switches the section to a stepper: "Koliko si bio na terminu?", round 52 px −/+ buttons ("Manje sati" / "Više sati"), the value "2 / 4" with "nastavna sata" below, and a full-width green (`#0B5A3E`) **"Spremi"** button. Saving sets `djelomicno`; choosing all hours saves as `prisutan`, 0 as `odsutan`.
- Before the class starts, the section is just a muted line: "Prisutnost možeš označiti kad termin počne." (`design/18`).
- The section appears only for my own classes (my groups, or classes for everyone), not for other groups' classes in Svi termini.
- **Djelomično in the buttons** (not drawn): the "Prisutan" button keeps its unselected look (white, green border and text) and is filled with light green `#BFE6D1` from the left in proportion to the hours (2 / 4 = half). The link reads "Djelomično · 2 / 4 nastavna sata" (opens the stepper at that value). Tapping "Prisutan" then sets full prisutan.

**Marks on day cards** (only in **Moji termini** of my study; Svi termini keeps its people icons). A 22 px white circle with a thin outline at the card's top right, 12 px icon:
- ✓ prisutan `#0B5A3E`, ✗ odsutan `#B3261E`, – nije održano `#52607A`, **"?"** (bold, `#52607A`) for an unmarked class that has already **ended** (not while it's running; it can still be marked from its start in Detalji). Future and running unmarked classes have no mark. A class for everyone (no group, TZK) counts from the earliest of my groups' added dates. The circle is drawn on top of the card (top 6, right 6), so the card's text doesn't move.
- `djelomicno`: the same green ✓ circle as prisutan, but its **left half** filled with light green `#BFE6D1` (always half, not in proportion to the hours) – matching the partly-filled "Prisutan" button in Detalji.

**Overview card in Postavke** (`design/21`): white card, checklist icon tile, title "Prisutnost", **"Sve ›"** on the right; no subtitle (the mockup's "Nastavni sati (po 45 min)" was removed). One compact row per subject + type for the current semester: subject name, type badge (e.g. PR in its colors), "14/16" bold, then a thin 6 px bar on `#E3E8F2` with "%" on the right. The bar is in the class type's label color (as in `design/21`–`22`); below 70 % it's `#B3261E` and a small red warning (triangle + "Ispod 70 %") appears. The 70 % is a fixed placeholder for now. Show at most 4 rows, the lowest percentages first (subjects with only "nije održano" aren't listed here). Rows are tappable (→ that subject's screen). With no marks yet: "Označi prisutnost u detaljima termina i ovdje ćeš vidjeti koliko si sati bio na nastavi." The card sits between "Moje grupe" and "Podsjetnici". "Current semester" = winter 1 Oct–end of Feb, summer 1 Mar–end of Sep (same rule as Kalendar's semester name, `semesterStart` in `utils/dates.dart`).

**Prisutnost – full list** (`design/22`, from "Sve ›"): back arrow, title "Prisutnost", subtitle "Računarstvo 3. godina PI · nastavni sati". One white card per subject, with a tappable row per type (badge, warning if below 70 %, "8/14", "%", chevron, bar below).

**Prisutnost – one subject** (`design/23`): back arrow, title "Arhitektura računala · LV"; summary card with type badge and full type name, big "24/32", "75 %", "nastavnih sati". Then a list of every held class of that subject + type, newest last: 32 px status circle (outlined in the status color), date and group "Pon, 26.10. · PI-LV1" bold, "11:30–14:30 · K3-13" muted, and on the right "Prisutan · 4/4" / "Odsutan · 0/4" / "Djelomično · 2/4" / "Nije održano" / "Nije označeno" in the status color. Tapping a row opens its Detalji, to fix a mark; the Prisutnost section also shows for a class I already marked even if its group is no longer mine. "Nije označeno" rows come from the weeks since my earliest group's added date (read through the cache-first `scheduleProvider`, one week at a time); their circle is dashed. The partly-there circle is half filled `#BFE6D1` like on day cards. The summary's word follows the counted hours ("24/32 · 75 % nastavna sata").

### Browsing another study (phase 8, done)
Design: `design/15` (quick dialog), `design/14` (browse view).
- **Header (Dan and Kalendar):** the program chip is now just a label (not tappable, `role=group`, "Moj studij") showing my study, with long text ellipsized. Next to it, a separate **48×48 search button** (`#1B3F85`, magnifier, aria "Pregledaj raspored drugog studija"). This replaces "tap the chip".
- **Quick dialog "Pregledaj drugi studij"** (`design/15`): dark scrim, white card (rounded 24) with a close button. It shows the current category and program ("Sveučilišni prijediplomski" / "Elektrotehnika i informacijska tehnologija"), then **Godina** and **Smjer** boxes (pre-selected to my study, same style as Korak 2). Below, a row "Drugi studij ili vrsta studija ›" opens the full Korak 1 → Korak 2 in browse mode. Buttons "Odustani" and **"Prikaži"**.
- Full browse Korak 1–2: title "Pregledaj raspored", no step counter, back arrow instead of the logo. **There's no Korak 3**: no group selection and no semester group scan. Korak 2's button: "Prikaži raspored · RI 2. godina". Only the week being viewed is downloaded.
- **Browse view** (`design/14`): the Dan screen for that program. The chip shows the browsed program, the Moji/Svi segmented control is replaced by a centered "Svi termini" title, and a **thin one-line** blue banner (`#1F4FD8`) sits directly under the header: eye icon + "Pregledavaš: RI 2. godina" (bold white). The way back is a **round blue 64 px button with ←** at the bottom left (tooltip "Natrag na moj raspored"; also jumps back to today); the nav pill then has only **Dan** and **Kalendar** and sits to its right (left 112, right 70).
- In browse mode: no attendance marks or buttons, no reminders, no blue dots, no people icons, and saved settings are untouched. Browsed weeks may use the normal cache.
- Built so far (step 6a): the browse state (`browseStudyProvider`) is **not saved** – after a restart it's always my own schedule. Browsed weeks come from `browseScheduleProvider` (same cache-first loading), so reminders, attendance and the group search only ever see my study. The quick dialog pre-selects the study being viewed (browsed or mine); picking my own study and "Prikaži" ends browsing; "Prikaži" always switches to the Dan tab. The back button ("Natrag na moj raspored", `backToMySchedule`) also jumps back to today (picking my own study in the dialog keeps the day). While browsing, the Moji/Svi switch is replaced by a centered "Svi termini" title and the chip shows the browsed study. Detalji opened in browse mode gets `attendance: false`. "Drugi studij ili vrsta studija ›" (under a divider, between the boxes and the buttons) closes the dialog and opens `StudyCategoryScreen(browse: true)` → `StudyScreen(browse: true)`; both share `startBrowsing` with the dialog.

### Group filtering
Filter by **exact group label**, never by prefix. Labels seen for Računarstvo 3.g. PI (week of 19.10.2026):
`PI-PR, PI-PR1, PI-PR2, PI-AV, PI-AV1, PI-AV2, PI-LV1…PI-LV5` (KV groups appear in other weeks).

My groups: `PI-PR`, `PI-PR1`, `PI-AV`, `PI-AV1`, `PI-LV1`, `PI-KV1` (`PI-PR1`/`PI-AV1` are Engleski jezik II).
Classes with no group label should show for everyone in the program (marked as "unknown group").
TZK (subject starts with "Tjelesna", e.g. "Tjelesna i zdravstvena kultura I", "Tjelesna kultura III") is one class for the whole year, but FERIT always labels it `…-LV1`: the parser drops that label and marks it `isForWholeYear`, so it shows for everyone as "Cijela godina" and adds no LV1 chip in Korak 3. FERIT's type (LV) is kept.

## Design (from Claude Design canvas "FERIT Raspored – App Design")
Phone frame 390×844. Font: **Inter** (400/500/600/700).

**Visual reference:** `design/` now holds real screenshots of the finished app from an iPhone (1179×2556 = 3× a 393×852 screen, so divide pixel measurements by 3). The original design-canvas mockups were replaced by them. Look at the matching screenshot before building or changing a screen. Where this brief and a screenshot disagree, the decisions written in this brief win (they're newer). Where the **current app** already does something differently from a mockup (e.g. the date format, "PI-LV1" without "Grupa", centered Napomena text, the Postavke cards), the current app wins too; use mockups only for things the app doesn't have yet.

### Colors
| Token | Hex | Use |
|---|---|---|
| navy | `#0F2A5C` | header background, primary text on white |
| navyLight | `#1B3F85` | chips, day buttons, segmented control bg |
| logoNavy | `#12294D` | app icon background, notification tint |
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
Later launches open straight into **Moji termini** with the saved choice. The onboarding screens come back only from Postavke ("Promijeni" / "Uredi"); that's the only place to change MY study or groups. Changing study (not groups) first warns that all attendance data will be deleted, see *Attendance*.
Choosing MY study always ends with Korak 3 (the group search); there's no way to skip it. Only browsing another study has no Korak 3.
Browsing another study (search button next to the program chip): **quick dialog "Pregledaj drugi studij"** (or full Korak 1 → Korak 2 via "Drugi studij ili vrsta studija") **→ Svi termini** for that program, in browse mode. No Korak 3 and nothing is saved, see *Browsing another study* below.

### Screens
1. **Početni zaslon (welcome):** logo (96 px), title "Kriva zgrada", tagline "Trpimirova ili Kampus?" (20 px semibold, primary blue), subtitle "Odaberi studij i grupe jednom i odmah vidi samo svoje termine." Navy curved bottom half with a graduation-cap icon, one white button **"Započni"**, and the small disclaimer "Neslužbena aplikacija, nije povezana s FERIT-om." Shown only on first launch.
2. **Korak 1/3 – Vrsta studija:** navy header "Odaberi studij" + "Korak 1/3". Title "Vrsta studija", hint *Odaberi vrstu studija, a u idućem koraku smjer i godinu.* Big white cards with ›: Sveučilišni prijediplomski, Stručni prijediplomski, Sveučilišni diplomski, Razlikovne obveze (only categories FERIT currently lists). Tap → Korak 2 for that category.
3. **Korak 2/3 – Smjer i godina:** header "Odaberi studij" + "Korak 2/3" with a back arrow in place of the logo (back to Korak 1; changed from the canvas, which had a "‹ Vrsta studija" link). Category as title, then that category's programs as accordion cards (one open; open = blue outline). An open card shows **Godina** boxes (1. / 2. / 3.) and **Smjer** boxes (e.g. IKT / ET) – equal width, as many per row as options, max 3. Old programs FERIT hides (`display:none`) are not listed. Button **"Dalje: odaberi grupe · IKT 1. godina"** (plain "Dalje: odaberi grupe", disabled, until chosen); saving closes Korak 1 and 2 together. The boxes map to a `{year}-{programId}` from the "ODABIR STUDIJA I GODINE" list. Opened from Postavke, the saved study is pre-selected and its card open. (In browse mode Korak 2 is the last step, see *Browsing another study*.) Pushed onboarding screens (Korak 1 and 2) show a back arrow in place of the logo, since they have no AppBar.
4. **Korak 3/3 – Odaberi grupe:** header shows the chosen program (e.g. "IKT 1. godina") and "Korak 3/3". Helper text: *Označi grupe u kojima si. Samo će se ti termini prikazivati u "Moji termini".* Groups are listed in sections by type: **Predavanja** (PR…), **Auditorne vježbe** (AV…), **Laboratorijske vježbe** (LV…), **Konstrukcijske vježbe** (KV…). Each group is a toggle chip outlined in its type color (e.g. LV chips `#8F3208`). The list is built from group labels found in the schedule, not hardcoded: starting from this week, the app downloads the semester's weeks one at a time (back and forward until an exam week, `N. ispitni tj.`; max 24), with a big centered spinner "Tražim grupe…" / "Pregledavam sve tjedne semestra." (no count); when the scan ends, the helper text and type cards fade in and slide up one after another, top to bottom (staggered, 350 ms each, 90 ms apart), and "Prikaži raspored" is disabled until then. Saving keeps only groups the scan found; changing study clears the saved groups. Outside a teaching week only this week's groups are used. A type with a single group is pre-selected on a fresh choice (after the scan finishes). After the scan, "Prikaži raspored" works with no groups selected. If the whole semester has no group labels (e.g. Računarstvo – Vinkovci), Korak 3 shows only a centered 88 px `#E5ECFD` circle with a crossed people icon (`Icons.group_off_outlined`, `#1A45B8`) and "Za ovaj studijski program nije pronađena niti jedna grupa", and the button reads **"Nastavi bez grupe"** (`design/06 · Korak 3 bez grupa.png`). Bottom button: **"Prikaži raspored"**.
5. **Moji termini (day view, main screen):** navy header with logo, program chip (planned: a non-tappable label) and a 48 px search button for browsing another study (planned, see *Browsing another study*; it does NOT change my study), segmented control "Moji termini / Svi termini", day buttons Pon–Sub with dates. Body: date (e.g. "Četvrtak, 22. listopada") on the left and "N. nastavni tj." on the right in one row, then a vertical timeline from 08:00 to at least 16:00, always one hour past the last class (48 px per hour; a card's top = minutes since 08:00 × 0.8) with class cards colored by type, showing time, subject, and "group · room". Only my groups are shown. Swiping the timeline goes to the next/previous day, skipping Sunday (Sat → next Mon, Mon → previous Sat), so it also changes the week; the new day slides in from that side (also after tapping a day button). Swiping the day buttons moves a whole week, same weekday. Whenever the week changes (any way), the old row of day buttons slides fully off screen and the new one slides in from the side it comes from. A swipe needs > 300 px/s, so slow drags and vertical scrolling don't trigger it.
6. **Svi termini:** same layout, but shows every class for the program. Overlapping classes go side by side in columns (50% / 50%). My classes (incl. classes for everyone) get a 16 px people icon (`Icons.people_outline`, same as "Moje grupe" in Postavke) at the right end of the time row, in the type's label color; no border and no caption (see `design/08 · Svi termini.png`). Moji termini shows no people icons; instead it shows attendance marks (✓ / ✗ / – / ?), see *Attendance*. Svi termini shows no attendance marks.
7. **Kalendar:** month grid (Pon–Ned), selected day `#1F4FD8`, rest of its week `#DCE6FD`, days outside the month muted. Title is just the month ("Listopad 2026.", no "· odaberi dan ili cijeli tjedan"). Above the button: "Zimski semestar" / "Ljetni semestar" from the selected day, no dates (changed from the canvas: too long). Button "Prikaži tjedan 19. – 24. 10." jumps to that week. Tapping a day only selects it in the calendar (no download); the button sets the day in Dan and switches to the Dan tab. ‹ › arrows next to the month title change month (added; not in the canvas).
8. **Postavke (settings):** white rounded cards with soft shadows. **"Moj studij"** card: light-blue icon tile (graduation cap), "Promijeni ›" (reopens Korak 1), study name large and bold (e.g. "IKT 1. godina"), full program name below ("Sveučilišni prijediplomski studij Elektrotehnika i informacijska tehnologija"). **"Moje grupe"** card: people icon, "Uredi ›" (reopens Korak 3), groups as chips in their class-type colors (PR, AV, LV, KV order), hint *Samo ti termini prikazuju se u "Moji termini".* Planned: a **"Prisutnost"** overview card (checklist icon, "Sve ›") below "Moje grupe" (`design/21`, see *Attendance*). No backup/export card. The design mockup leaves out "Promijeni ›", "Uredi ›" and the Podsjetnici card; keep all three as they are in the app. "Promijeni ›" now first shows the warning dialog (`design/24`) when attendance data exists. Footer: "Neslužbena aplikacija · podaci s ferit.unios.hr". No login and no logout.
9. **Detalji termina (dialog over day view):** dark scrim; a card in the class-type background color with a close button (44 px), type badge (e.g. "LV · Laboratorijske vježbe"), subject, time (large, in the type's label color), date, room, professor, group, and "Termin u semestru" with count "5/15" and a progress bar. No Google Calendar button in the current design. Planned: a **"Prisutnost"** section with "Prisutan" / "Odsutan" / "Nije održano" + "Bio sam samo dio termina" (`design/16`–`20`, see *Attendance*). The dialog grows to fit it (the info rows keep their equal size; the attendance section adds its own height per state); on small phones it scrolls.
10. **Dan bez nastave (empty state):** when a day has no classes for my groups: "Danas nema nastave" / "Slobodan dan za tvoje grupe. Uživaj u pauzi."

Consistency: every header's first row is at least 48 px (the program chip's height; the chip is exactly 48 px with text scaling capped at 1.15), so Dan, Kalendar and Postavke headers and the 46 px logo line up. Every header title (onboarding, Postavke, attendance screens) is one line at **20 px** (`headerTitleSize`), ellipsized if too long; the attendance subject screen uses the subject as the title and "LV · Laboratorijske vježbe" as the subtitle. Every Detalji dialog is as big as a full one (professor + "Termin u semestru"). The info rows always start at the top; the bottom slot (count, or the Napomena box in its place when there's no count, or both) sits at the bottom, with any free space in between. Class cards pick a layout from their height (minutes × 0.8 px): from 68 px time + subject (2 lines) + group · room; from 46 px time + subject (1 line); shorter (e.g. a 30-min class, 24 px) one line "Subject  08:00–08:30" with the name first, a 16 px attendance circle centered on the right. The change-study warning's two buttons always share one font size: 16 px, or smaller so the longer label fits (measured with a TextPainter). Nav labels shrink instead of wrapping. Onboarding and dialog text is a bit smaller than the canvas (Korak 1 title 24, cards 16; Korak 2 title 20, boxes 44 px with 16 px text; dialog subject 20, time 24).

Kolokvij / kontrolna zadaća (`design/11 · Ispit.png`): a class whose note mentions kolokvij, kontrolna, ispit or usmeni gets a 2 px `#FFB224` border (painted on top, content doesn't move) and a 14 px yellow pen (`Icons.edit_outlined`) after the time; its day button gets the same border, counting only the classes shown in the current mode. Any note appears in Detalji as a "Napomena" box (white 60 %, rounded 16, note icon + label in the type color, text centered, first letter capitalized; `design/20 · Detalji termina napomena i prisutnost.png`).

Also needed in code (not drawn): loading and error states (e.g. no internet → show the cached schedule with a note).

Bottom nav: floating white pill (64 px tall, 14 px from the bottom, shadow) with 3 items: **Dan**, **Kalendar**, **Postavke** (sliders icon). Active item = `#E5ECFD` pill with `#1A45B8` bold text.

## Planned phases
1. `Lecture` model + hardcoded data in a simple list
2. Download one real page with `http`
3. Parse HTML into `Lecture` objects with `html`
4. State management (Riverpod) with loading/error states
5. Onboarding (Započni → Korak 1 vrsta studija → Korak 2 smjer → Korak 3 grupe) + local storage (`shared_preferences`); skip onboarding when a choice is saved
6. Real UI from the design (Dan, Svi termini, Kalendar, Postavke, Detalji, empty state)
7. Extras: offline cache, notifications, highlighting changes/makeup classes – **done** (offline cache + refresh, blue dot for new/changed/makeup classes, class reminders, cache cleanup, app icon and name). 
8. **Done:** attendance (Prisutnost) counted in 45-min teaching hours, with marking in Detalji (incl. partial), marks in Moji termini, the Postavke overview card, the full list and subject screens, and the warning that changing study deletes it; a search button next to the program chip for browsing another study (quick dialog or Korak 1–2, no groups, nothing saved). (A "Preskoči" button in Korak 3 was considered and dropped.) Canvas artboards `13`–`24` cover these; their screenshots go in `design/` before building. Suggested order: attendance model + hours → Detalji marking → day marks → overview card + list screens → change-study warning → browse mode.
