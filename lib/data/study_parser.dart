import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;

import 'package:ferit_raspored/models/study_program.dart';

// ".../2026-10-19/3-59#raspored" -> year 3, code 3-59
final _codePattern = RegExp(r'/(\d+)-(\d+)#raspored');
// "3.g." / "1. g." inside a link label
final _yearPattern = RegExp(r'\d+\.\s*g\.');

const _categoryPrefixes = {
  'Sveučilišni prijediplomski studij': StudyCategory.undergraduate,
  'Sveučilišni diplomski studij': StudyCategory.graduate,
  'Stručni studij': StudyCategory.professional,
  'Razlikovne obveze,': StudyCategory.bridging,
};

/// Reads the "ODABIR STUDIJA I GODINE" block of any schedule page.
List<StudyProgram> parseStudyPrograms(String html) {
  final document = html_parser.parse(html);
  final block = document.querySelector('#odabir-studija-godine-div');
  if (block == null) {
    return [];
  }

  final programs = <StudyProgram>[];
  for (final paragraph in block.querySelectorAll('p')) {
    final program = _parseProgram(paragraph);
    if (program != null) {
      programs.add(program);
    }
  }
  return programs;
}

/// <p>Sveučilišni prijediplomski studij Računarstvo<br /><a ...>1.g. PI</a>...
StudyProgram? _parseProgram(Element paragraph) {
  final heading = paragraph.nodes.whereType<Text>().firstOrNull?.text.trim();
  if (heading == null) {
    return null;
  }

  for (final MapEntry(key: prefix, value: category)
      in _categoryPrefixes.entries) {
    if (heading.startsWith(prefix)) {
      final options = paragraph
          .querySelectorAll('a')
          .map(_parseOption)
          .nonNulls
          .toList();
      if (options.isEmpty) {
        return null;
      }
      return StudyProgram(
        category: category,
        name: heading.substring(prefix.length).trim(),
        options: options,
      );
    }
  }
  return null;
}

StudyOption? _parseOption(Element link) {
  final label = link.text.trim();
  final match = _codePattern.firstMatch(link.attributes['href'] ?? '');
  // FERIT hides old programs (class 'stari', style 'display:none').
  final isHidden = (link.attributes['style'] ?? '').contains('display:none');
  if (label.isEmpty || match == null || isHidden) {
    return null;
  }

  return StudyOption(
    code: '${match.group(1)}-${match.group(2)}',
    year: int.parse(match.group(1)!),
    // "IKT 1.g." -> "IKT", "1.g. PI" -> "PI", "1.g." -> ""
    track: label
        .replaceFirst(_yearPattern, '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim(),
  );
}
