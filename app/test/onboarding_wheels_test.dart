import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sitara/data/repository.dart';
import 'package:sitara/features/onboarding/birth_steps.dart';
import 'package:sitara/services/local_store.dart';
import 'package:sitara/state/profile.dart';

/// The wheels' entrance (1.0.2, 10 Dec 2026): while the date and time wheels rise in, they are drawn
/// once and moved as a picture, not redrawn on every frame (that dropped frames on a Galaxy S24 Ultra).
void main() {
  setUp(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    await LocalStore.load();
  });

  Future<void> expectDrawnOnce(WidgetTester tester, Widget step) async {
    await tester.pumpWidget(ProfileScope(
      controller: ProfileController(MockRepository()),
      child: MaterialApp(home: Scaffold(body: step)),
    ));
    // Walking up from the wheels, a repaint boundary must come before the rise (FadeRise's slide),
    // or every frame of the rise repaints the wheels with it.
    RenderObject? r = tester.renderObject(find.byType(CupertinoDatePicker));
    while (r is! RenderRepaintBoundary) {
      expect(r, isNot(isA<RenderFractionalTranslation>()),
          reason: 'the wheels need their own repaint boundary inside the rise');
      r = r!.parent;
    }
    final boundary = r;
    // Through the whole rise (240 ms delay plus 900 ms), about 70 frames at 60 per second.
    for (var i = 0; i < 75; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final paints = boundary.debugSymmetricPaintCount; // times the wheels were redrawn along with the rise
    expect(paints, lessThan(5), reason: 'the wheels were redrawn $paints times during their entrance');
    await tester.pumpAndSettle();
  }

  testWidgets('the date wheels are not redrawn while they rise in', (tester) async {
    await expectDrawnOnce(tester, DobStep(onBack: () {}, onNext: () {}));
  });

  testWidgets('the time wheels are not redrawn while they rise in', (tester) async {
    await expectDrawnOnce(tester, TimeStep(onBack: () {}, onNext: () {}, onDontKnow: () {}));
  });
}
