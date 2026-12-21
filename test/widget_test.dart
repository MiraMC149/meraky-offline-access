import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offline_tasks/screens/onboarding_screen.dart';

void main() {
  testWidgets('onboarding reports when the user is done', (tester) async {
    var done = false;
    await tester.pumpWidget(
      MaterialApp(home: OnboardingScreen(onDone: () => done = true)),
    );

    await tester.ensureVisible(find.text('Get started'));
    await tester.tap(find.text('Get started'));

    expect(done, isTrue);
  });
}
