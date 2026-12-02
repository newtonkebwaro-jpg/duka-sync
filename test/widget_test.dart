import 'package:flutter_test/flutter_test.dart';
import 'package:duka_sync/main.dart';

void main() {
  testWidgets('DukaSync loads', (WidgetTester tester) async {
    await tester.pumpWidget(const DukaSyncApp());
    expect(find.text('Karibu Duka Sync!'), findsOneWidget);
  });
}