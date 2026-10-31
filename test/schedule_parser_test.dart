import 'package:flutter_test/flutter_test.dart';

import 'package:ferit_raspored/data/schedule_parser.dart';
import 'package:ferit_raspored/models/lecture.dart';

// One real block from 2026-10-19/3-59, and one made-up block without a group.
const _html = '''
<div class='blokovi blok828172 LV' style='top:160.65px;'>
<div class='thumbnail' >
 <p style='height:136.7px;'>Arhitektura računala  <br /> K3-13 (4/15)</p>
<span class='hide dodatno828172'>LV - laboratorijske vježbe<br />
<a href='https://www.ferit.unios.hr/upisi-i-studijski-programi/sveucilisni-prijediplomski-studij#programsko-inzenjerstvo#PR5-01'>Arhitektura računala (PR5-01)</a>  <br />
11:30 - 14:30<br />
<a href='https://www.ferit.unios.hr/fakultet/imenik-djelatnika#lukrecia-vulic'>VULIĆ LUKRECIA</a> <br />
 (4/15)<br />
<br /><a href='#87092' class='otvorigrupestudenata'>Otvori grupu PI-LV3</a><br />
<a href='https://www.google.com/calendar/render?action=TEMPLATE&text=x&dates=20261019T093000Z/20261019T123000Z&details=x' target='_blank'>Dodaj u google kalendar</a>
</span></div></div>
<div class='blokovi blok1 Nepoznato'>
<div class='thumbnail' >
 <p>Nadoknada predavanja  <br /> P1 (1/1)</p>
<span class='hide'>Nepoznato<br />
<a href='https://www.google.com/calendar/render?action=TEMPLATE&dates=20261022T140000Z%2F20261022T153000Z'>Dodaj u google kalendar</a>
</span></div></div>
''';

// A real TZK block from 2026-10-19/2-59: one class for the whole year,
// but FERIT labels it "PI-LV1".
const _tzkHtml = '''
<div class='blokovi blok827684 LV' style='top:424.58px;'>
<div class='thumbnail' >
 <p style='height:67.85px;'>Tjelesna kultura III  <br /> D-GV (6/30)</p>
<span class='hide dodatno827684'>LV - laboratorijske vježbe<br />
17:15 - 18:45<br />
<a href='https://www.ferit.unios.hr/fakultet/imenik-djelatnika#petar-kerze'>KERŽE PETAR</a> <br />
<br /><a href='#87039' class='otvorigrupestudenata'>Otvori grupu PI-LV1</a><br />
<a href='https://www.google.com/calendar/render?action=TEMPLATE&dates=20261019T151500Z/20261019T164500Z&details=x' target='_blank'>Dodaj u google kalendar</a>
</span></div></div>
''';

void main() {
  final lectures = parseSchedule(_html);

  test('reads the week label', () {
    // The real page has a second link with the same class, before it.
    const page =
        '<a class="kalendarski-pregled" href="#kalendar">Prikaži&nbsp;pregled '
        'izvođenja nastave i ispita u kalendarskom obliku</a>'
        "<a href='#kalendar' class='kalendarski-pregled' id='kalendar'>"
        '4. nastavni tj. </a>';
    expect(parseWeekSchedule(page + _html).weekLabel, '4. nastavni tj.');
    expect(parseWeekSchedule(_html).weekLabel, isNull);
  });

  test('finds every block', () {
    expect(lectures.length, 2);
  });

  test('reads all fields of a normal block', () {
    final lab = lectures[0];
    expect(lab.subject, 'Arhitektura računala');
    expect(lab.type, LectureType.lv);
    expect(lab.room, 'K3-13');
    expect(lab.professor, 'VULIĆ LUKRECIA');
    expect(lab.group, 'PI-LV3');
    expect(lab.occurrence, 4);
    expect(lab.totalOccurrences, 15);
    expect(lab.start.toUtc(), DateTime.utc(2026, 10, 19, 9, 30));
    expect(lab.end.toUtc(), DateTime.utc(2026, 10, 19, 12, 30));
  });

  test('block without a group label gets group null', () {
    final makeup = lectures[1];
    expect(makeup.group, isNull);
    expect(makeup.type, LectureType.unknown);
    expect(makeup.professor, '');
    expect(makeup.start.toUtc(), DateTime.utc(2026, 10, 22, 14, 0));
  });

  test('TZK is for the whole year, not just LV1', () {
    final tzk = parseSchedule(_tzkHtml).single;
    expect(tzk.subject, 'Tjelesna kultura III');
    expect(tzk.isForWholeYear, isTrue);
    expect(tzk.group, isNull); // no fake LV1 chip in Korak 3
    expect(tzk.groupLabel, 'Cijela godina');
    // A student in LV2 sees it too.
    expect(tzk.isForGroups({'PI-PR', 'PI-LV2'}), isTrue);
  });
}
