import 'package:flutter_test/flutter_test.dart';

import 'package:ferit_raspored/data/study_parser.dart';
import 'package:ferit_raspored/models/study_program.dart';

// Shortened copy of the real "ODABIR STUDIJA I GODINE" block.
const _html = '''
<div class='odabir-studija-godine predodabir' id='odabir-studija-godine-div'><div>
<h3 id='predodabir'>ODABIR STUDIJA I GODINE</h3>
<p>Sveučilišni prijediplomski studij Elektrotehnika i informacijska tehnologija<br /><a href='https://www.ferit.unios.hr/studenti/raspored-nastave-i-ispita/2026-10-19/1-65#raspored' class=' ' >IKT 1.g.</a><a href='https://www.ferit.unios.hr/studenti/raspored-nastave-i-ispita/2026-10-19/1-64#raspored' class=' ' >ET 1.g.</a><a href='https://www.ferit.unios.hr/studenti/raspored-nastave-i-ispita/2026-10-19/2-1#raspored' class=' stari' style='display:none;'>EE 2.g. (stari)</a></p>
<p>Sveučilišni prijediplomski studij Računarstvo<br /><a href='https://www.ferit.unios.hr/studenti/raspored-nastave-i-ispita/2026-10-19/2-2#raspored' class=' ' ></a><a href='https://www.ferit.unios.hr/studenti/raspored-nastave-i-ispita/2026-10-19/3-59#raspored' class='selected ' > 3.g. PI</a><a href='https://www.ferit.unios.hr/studenti/raspored-nastave-i-ispita/2026-10-19/3-60#raspored' class=' ' >3.g. RI</a></p>
<p>Stručni studij Računarstvo<br /><a href='https://www.ferit.unios.hr/studenti/raspored-nastave-i-ispita/2026-10-19/1-53#raspored' class=' ' >1.g.</a></p>
</div></div>
''';

void main() {
  final programs = parseStudyPrograms(_html);

  test('finds every program with its category and name', () {
    expect(programs.map((p) => p.name), [
      'Elektrotehnika i informacijska tehnologija',
      'Računarstvo',
      'Računarstvo',
    ]);
    expect(programs[1].category, StudyCategory.undergraduate);
    expect(programs[2].category, StudyCategory.professional);
  });

  test('reads code, year and smjer from each link', () {
    final pi = programs[1].options.first;
    expect(pi.code, '3-59');
    expect(pi.year, 3);
    expect(pi.track, 'PI');
  });

  test('skips empty links', () {
    expect(programs[1].options.length, 2);
  });

  test('skips old programs FERIT hides', () {
    // "EE 2.g. (stari)" has style='display:none' on the page.
    expect(programs[0].options.map((o) => o.track), ['IKT', 'ET']);
  });

  test('program without smjer gets the program name in the header', () {
    final program = programs[2];
    expect(program.options.single.track, '');
    expect(
      program.displayName(program.options.single),
      'Računarstvo 1. godina',
    );
  });

  test('old program keeps the program name in the header', () {
    const old = StudyOption(code: '3-2', year: 3, track: '(stari)');
    expect(programs[1].displayName(old), 'Računarstvo (stari) 3. godina');
  });

  test('full name puts back the prefix the parser removed', () {
    expect(
      programs[1].fullName,
      'Sveučilišni prijediplomski studij Računarstvo',
    );
    expect(programs[2].fullName, 'Stručni studij Računarstvo');
  });
}
