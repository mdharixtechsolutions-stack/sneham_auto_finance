import 'package:flutter_test/flutter_test.dart';
import 'package:sneham_auto_mobile/main.dart';

void main() {
  testWidgets('App builds smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const SnehamAutoApp());
    expect(find.byType(SnehamAutoApp), findsOneWidget);
  });
}
