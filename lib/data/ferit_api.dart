import 'package:http/http.dart' as http;

const _baseUrl = 'https://www.ferit.unios.hr/studenti/raspored-nastave-i-ispita';

/// Downloads the raw HTML of one week's schedule.
///
/// [date] can be any day in the wanted week; FERIT shows that whole week.
/// [studyCode] is `{year}-{programId}`, e.g. `3-59` = Računarstvo 3.g. PI.
Future<String> fetchSchedulePage(DateTime date, String studyCode) async {
  final day = '${date.year}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
  final url = Uri.parse('$_baseUrl/$day/$studyCode');

  final response = await http.get(url);

  if (response.statusCode != 200) {
    throw Exception('FERIT je vratio status ${response.statusCode}');
  }
  return response.body;
}
