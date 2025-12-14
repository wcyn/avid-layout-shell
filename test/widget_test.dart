// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:avid_layout_shell/main.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await dotenv.load(fileName: ".env");
  });

  testWidgets('AppShell shows error when no session ID provided', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const AppShell());
    await tester.pumpAndSettle();

    // Verify that error message is shown when no session ID is provided
    expect(find.textContaining('No session ID provided'), findsOneWidget);
  });
}
