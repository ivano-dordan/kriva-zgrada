import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;

import 'package:ferit_raspored/models/lecture.dart';
import 'package:ferit_raspored/models/week_schedule.dart';

// "(16/30)" -> 16 and 30
final _countPattern = RegExp(r'\((\d+)/(\d+)\)');
// "dates=20261019T060000Z/20261019T091500Z" (the "/" is sometimes "%2F")
final _datesPattern = RegExp(r'dates=(\d{8}T\d{6}Z)(?:/|%2F)(\d{8}T\d{6}Z)');

/// Turns one downloaded schedule page into its lectures and week label.
WeekSchedule parseWeekSchedule(String html) {
  final document = html_parser.parse(html);
  // <a class='kalendarski-pregled' id='kalendar'>4. nastavni tj. </a>
  // By id: another link on the page has the same class.
  final weekLabel = document.querySelector('a#kalendar')?.text.trim();

  return WeekSchedule(
    lectures: _parseLectures(document),
    weekLabel: weekLabel == null || weekLabel.isEmpty ? null : weekLabel,
  );
}

/// Turns one downloaded schedule page into a list of lectures.
List<Lecture> parseSchedule(String html) =>
    _parseLectures(html_parser.parse(html));

List<Lecture> _parseLectures(Document document) {
  final lectures = <Lecture>[];

  for (final block in document.querySelectorAll('div.blokovi')) {
    final lecture = _parseBlock(block);
    if (lecture != null) {
      lectures.add(lecture);
    }
  }
  return lectures;
}

/// Returns null if the block is missing something we can't do without.
Lecture? _parseBlock(Element block) {
  final calendarHref = block
      .querySelector('a[href*="google.com/calendar"]')
      ?.attributes['href'];
  final dates = _datesPattern.firstMatch(calendarHref ?? '');
  final title = block.querySelector('p');
  if (dates == null || title == null) {
    return null;
  }

  // <p>Subject <br /> Room (16/30)</p> -> the two text pieces around <br>
  final lines = title.nodes
      .whereType<Text>()
      .map((node) => node.text.trim())
      .where((line) => line.isNotEmpty)
      .toList();
  final subject = lines.isNotEmpty ? lines[0] : '';
  final roomLine = lines.length > 1 ? lines[1] : '';
  // Usually on the room line, but after the note when there is one:
  // <p>Matematika I <br/> K2-1 <br/><i>kontrolna zadaća</i>(18/30)</p>
  final count = lines.map(_countPattern.firstMatch).nonNulls.firstOrNull;
  // The note is the orange <i> inside <p>, e.g. "kontrolna zadaća".
  final note = title.querySelector('i')?.text.trim();

  // The block's CSS classes include the type, e.g. "blokovi blok828131 PR".
  final type = LectureType.values.firstWhere(
    (type) => block.classes.contains(type.code),
    orElse: () => LectureType.unknown,
  );

  final groupLink = block.querySelector('a.otvorigrupestudenata');
  final group = groupLink?.text.replaceFirst('Otvori grupu', '').trim();
  // TZK ("Tjelesna i zdravstvena kultura I", "Tjelesna kultura III") is
  // one class for the whole year, but FERIT always labels it "…-LV1".
  final isForWholeYear = subject.startsWith('Tjelesna');

  final professor = block
      .querySelectorAll('a[href*="imenik-djelatnika"]')
      .map((link) => link.text.trim())
      .join(', ');

  return Lecture(
    subject: subject,
    type: type,
    start: DateTime.parse(dates.group(1)!).toLocal(),
    end: DateTime.parse(dates.group(2)!).toLocal(),
    room: roomLine.replaceFirst(_countPattern, '').trim(),
    professor: professor,
    // Not kept for TZK, so it doesn't add a fake LV1 chip in Korak 3.
    group: group == null || group.isEmpty || isForWholeYear ? null : group,
    occurrence: int.parse(count?.group(1) ?? '0'),
    totalOccurrences: int.parse(count?.group(2) ?? '0'),
    isForWholeYear: isForWholeYear,
    note: note == null || note.isEmpty ? null : note,
  );
}
