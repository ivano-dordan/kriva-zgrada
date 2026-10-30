import 'package:flutter_test/flutter_test.dart';

import 'package:ferit_raspored/main.dart';

void main() {
  testWidgets('shows only my groups, matched exactly', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Moji termini'), findsOneWidget);
    expect(find.textContaining('PI-AV1'), findsOneWidget);
    expect(find.textContaining('PI-AV2'), findsNothing);
    expect(find.textContaining('PI-PR1'), findsOneWidget);
    expect(find.textContaining('PI-PR2'), findsNothing);
  });
}
