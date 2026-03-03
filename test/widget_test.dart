import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ledger_grith/main.dart';

void main() {
  testWidgets('App renders LedgerGrith title', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: LedgerGrithApp()));
    await tester.pump();

    expect(find.text('LedgerGrith'), findsOneWidget);
  });
}
