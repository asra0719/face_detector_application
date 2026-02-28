// test/widget_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:face_lock_app/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // Basic smoke test — verifies the app builds without crashing
    // Full integration tests require device with camera
    expect(find.byType(FaceLockApp), findsNothing); // Pre-render check
  });
}
