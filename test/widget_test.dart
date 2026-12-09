import 'package:flutter_test/flutter_test.dart';
import 'package:user/main.dart';

void main() {
  testWidgets('App load test', (WidgetTester tester) async {
    await tester.pumpWidget(const InventoryUserApp());
    expect(find.byType(InventoryUserApp), findsOneWidget);
  });
}
