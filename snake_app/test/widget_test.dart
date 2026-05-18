import 'package:flutter_test/flutter_test.dart';
import 'package:snake_app/main.dart';

void main() {
  testWidgets('App renders without error', (WidgetTester tester) async {
    await tester.pumpWidget(const SnakeApp());
    expect(find.byType(GameScreen), findsOneWidget);
  });
}
