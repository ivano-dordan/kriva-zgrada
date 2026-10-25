# FERIT Raspored – project brief for Claude

## Who I am and how to help me
- 3rd-year undergraduate Computer Science student at FERIT Osijek (Programsko inženjerstvo, PI).
- Beginner in Flutter: I've finished CRUD and to-do apps from Maximilian Schwarzmüller's Udemy course.
- **Learning mode:** I want to understand what's happening, not just get code.
  - Before writing code, explain in a few sentences *what* we're doing and *why*.
  - Work in small steps. Each step must end with something I can run.
  - Explain new concepts (async/await, futures, parsing, state management) when they first appear.
  - Prefer showing me the code and letting me type it over silently editing many files.
  - Point out when something is a common pattern I'll see again.
- I'll commit to Git after each working step.

## The app
An unofficial, better-designed schedule app for FERIT that shows each student **only their own classes**.

- Platform: Android/iOS only (Flutter web is not a goal – CORS would block reading FERIT's site).
- UI language: Croatian.
- **v1 has no AAI@EduHr login.** The student picks study program → year → their groups, and the choice is saved on the phone. Login may come later, only with FERIT's permission.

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
- a "Dodaj u google kalendar" link whose URL contains exact UTC start/end in `dates=20261020T121500Z%2F20261020T134500Z`

Be polite to FERIT's server: cache results locally, don't refetch on every screen change.

### Group filtering
Filter by **exact group label**, never by prefix. Labels seen for Računarstvo 3.g. PI (week of 19.10.2026):
`PI-PR, PI-PR1, PI-PR2, PI-AV, PI-AV1, PI-AV2, PI-LV1…PI-LV5` (KV groups appear in other weeks).

My groups: `PI-PR`, `PI-AV`, `PI-AV1`, `PI-LV1`, `PI-KV1` (+ probably `PI-PR1` or `PI-PR2` for Engleski jezik II – still to confirm).
Classes with no group label should show for everyone in the program (marked as "unknown group").

## Design (from Claude Design canvas "FERIT Raspored – App Design")
Phone frame 390×844. Font: **Inter** (400/500/600/700).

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
| danger | `#B3261E` | "Odjava" (logout) |
| accentYellow | `#FFB224` | logo accents |
| accentBlue | `#6CB6FF` | logo accents |

Class-type colors (card background / label color):
- PR (lecture): `#DDF4EA` / `#0B5A3E` (green)
- LV (lab): `#FFE0D2` / `#8F3208` (orange)
- KV (construction exercises): `#FFF0B3` / `#6B4E00` (yellow)
- AV (auditory exercises): `#E0E9FF` / `#1A45B8` (blue)

### Screens
1. **Prijava (welcome):** logo, title "Neslužbeni FERIT raspored", buttons "Prijava s AAI@EduHr" (later) and "Nastavi kao gost". Navy curved bottom half.
2. **Odabir studija (picker):** tabs Sveuč. prijediplomski / Stručni / Sveuč. diplomski / Razlikovne; program sections with year chips; "Nedavno" (recent). Variant B: Godina 1/2/3 + Smjer chips, button "Prikaži raspored · …".
3. **Group picker (to add):** choose own groups from labels found on the program page.
4. **Dan (day view):** navy header with logo + program chip (tap to change), segmented control "Moji termini / Svi termini", day buttons Pon–Sub with date; body shows date + "N. nastavni tj." and a vertical timeline 08:00–… (48 px per hour) with class cards (time, subject, group · room). In "Svi termini", my classes have a navy outline.
5. **Kalendar:** month grid (Pon–Ned), selected week highlighted, button "Prikaži tjedan 19. – 24. 10.", semester info text.
6. **Detalji termina (bottom sheet/dialog):** type badge, subject, time, date, room, professor, group, "Termin u semestru 5/15" progress bar, button "Dodaj u Google kalendar".
7. **Profil:** for guests – button to log in; later name/email + Odjava.

Bottom nav: floating white pill with 3 items – Dan, Kalendar, Profil (active = `#E5ECFD` pill, `#1A45B8` text).

## Planned phases
1. `Lecture` model + hardcoded data in a simple list
2. Download one real page with `http`
3. Parse HTML into `Lecture` objects with `html`
4. State management (Riverpod) with loading/error states
5. Onboarding (program → year → groups) + local storage (`shared_preferences`)
6. Real UI from the design
7. Extras: offline cache, notifications, highlighting changes/makeup classes
