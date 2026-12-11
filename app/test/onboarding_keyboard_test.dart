import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sitara/data/repository.dart';
import 'package:sitara/features/onboarding/intro_step.dart';
import 'package:sitara/services/local_store.dart';
import 'package:sitara/state/profile.dart';

/// The onboarding stutter fix (9 Dec 2026): on the name screen the keyboard never moves while a screen
/// is fading. It opens only after the screen has arrived, and Continue waits for it to be fully down.
void main() {
  setUp(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    await LocalStore.load();
  });

  Future<ProfileController> pumpName(WidgetTester tester, {required VoidCallback onNext, VoidCallback? onBack}) async {
    final p = ProfileController(MockRepository());
    await tester.pumpWidget(ProfileScope(
      controller: p,
      child: MaterialApp(home: Scaffold(body: NameStep(onBack: onBack ?? () {}, onNext: onNext))),
    ));
    return p;
  }

  bool focused(WidgetTester tester) => tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus;

  testWidgets('the keyboard waits until the screen has arrived', (tester) async {
    await pumpName(tester, onNext: () {});
    await tester.pump();
    expect(focused(tester), isFalse, reason: 'no keyboard on the first frame, while the screen fades in');
    await tester.pump(const Duration(milliseconds: 500));
    expect(focused(tester), isFalse, reason: 'the 520 ms cross-fade is still running');
    await tester.pump(const Duration(milliseconds: 150));
    expect(focused(tester), isTrue);
    await tester.pumpAndSettle();
  });

  testWidgets('Continue waits for the keyboard to finish closing', (tester) async {
    var next = 0;
    final p = await pumpName(tester, onNext: () => next++);
    await tester.pump(const Duration(milliseconds: 700));
    await tester.enterText(find.byType(TextField), '  Asha ');
    await tester.pump();

    tester.view.viewInsets = const FakeViewPadding(bottom: 900); // keyboard up
    addTearDown(tester.view.resetViewInsets);
    await tester.pump();

    await tester.tap(find.text('Continue'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(p.name, 'Asha');
    expect(next, 0, reason: 'keyboard still closing');
    expect(focused(tester), isFalse);

    // A second tap while waiting does nothing.
    await tester.tap(find.text('Continue'), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 300));
    expect(next, 0);

    tester.view.viewInsets = FakeViewPadding.zero; // keyboard down
    await tester.pump(const Duration(milliseconds: 50));
    expect(next, 1);

    // Leaving: no more taps on the outgoing screen.
    await tester.tap(find.text('Continue'), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 50));
    expect(next, 1);
    await tester.pumpAndSettle();
  });

  testWidgets('a keyboard that never reports closed holds Continue for at most a second', (tester) async {
    var next = 0;
    await pumpName(tester, onNext: () => next++);
    await tester.pump(const Duration(milliseconds: 700));
    await tester.enterText(find.byType(TextField), 'Asha');
    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    addTearDown(tester.view.resetViewInsets);
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await tester.pump(const Duration(milliseconds: 900));
    expect(next, 0);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1100)));
    await tester.pump(const Duration(milliseconds: 50));
    expect(next, 1);
    await tester.pumpAndSettle();
  });

  testWidgets('Back also lets the keyboard close first', (tester) async {
    var back = 0;
    await pumpName(tester, onNext: () {}, onBack: () => back++);
    await tester.pump(const Duration(milliseconds: 700));
    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    addTearDown(tester.view.resetViewInsets);
    await tester.pump();
    await tester.tap(find.byTooltip('Back'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(back, 0);
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pump(const Duration(milliseconds: 50));
    expect(back, 1);
    await tester.pumpAndSettle();
  });
}
