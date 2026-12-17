// Widget test for the Salat Time app.
//
// Verifies the app builds and shows its main title.

import 'package:flutter_test/flutter_test.dart';
import 'package:salat_time/main.dart';

void main() {
  testWidgets('Salat app shows title', (WidgetTester tester) async {
    // Build the app and trigger a frame.
    await tester.pumpWidget(const SalatTimeApp());

    // Verify the app title is displayed.
    expect(find.text('Salat Alert'), findsOneWidget);
  });
}
