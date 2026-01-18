import 'package:flutter_test/flutter_test.dart';
import 'package:water_guard/main.dart';

void main() {
  testWidgets('Water Guard app loads correctly', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const WaterGuardApp());

    // Verify that the app renders without errors
    expect(find.byType(WaterGuardApp), findsOneWidget);
  });
}
