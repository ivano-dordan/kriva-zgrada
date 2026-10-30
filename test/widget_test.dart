import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ferit_raspored/data/dummy_lectures.dart';
import 'package:ferit_raspored/main.dart';
import 'package:ferit_raspored/providers/schedule_provider.dart';

void main() {
  testWidgets('shows only my groups, matched exactly', (tester) async {
    // Use the dummy week instead of downloading from FERIT.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [scheduleProvider.overrideWith((ref) => dummyLectures)],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Moji termini'), findsOneWidget);
    expect(find.textContaining('PI-AV1'), findsOneWidget);
    expect(find.textContaining('PI-AV2'), findsNothing);
    expect(find.textContaining('PI-PR1'), findsOneWidget);
    expect(find.textContaining('PI-PR2'), findsNothing);
  });

  testWidgets('shows a retry button when the download fails', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          scheduleProvider.overrideWith((ref) => throw Exception('offline')),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pokušaj ponovno'), findsOneWidget);
  });
}
