// The reveal screens must fit every phone (overflow seen on an iPhone 17 sized screen, 4 Dec 2026).
// flutter_test draws every letter as a full square, wider than the real fonts, so a screen that fits
// here fits on the phone with room to spare.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sitara/core/theme.dart';
import 'package:sitara/data/repository.dart';
import 'package:sitara/features/onboarding/sign_reveal_steps.dart';
import 'package:sitara/features/reveal/reveal_screen.dart';
import 'package:sitara/services/local_store.dart';
import 'package:sitara/state/profile.dart';

const sizes = {
  'iPhone SE': Size(375, 667),
  'iPhone 17': Size(402, 874),
  'iPhone 17 Pro Max': Size(440, 956),
  'Galaxy S24 Ultra': Size(384, 832),
};

/// The trait bank read straight from the file (no asset loading inside the test zone).
TraitBank _traits() {
  final j = jsonDecode(File('assets/content/traits.json').readAsStringSync()) as Map<String, dynamic>;
  Map<String, ({String nickname, String line})> read(Map<String, dynamic> m) => {
        for (final e in m.entries) e.key: (nickname: e.value['nickname'] as String, line: e.value['line'] as String),
      };
  return TraitBank(read(j['sun'] as Map<String, dynamic>), read(j['moon'] as Map<String, dynamic>),
      (j['pair'] as Map).cast<String, String>());
}

void main() {
  setUp(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    await LocalStore.load();
  });

  Future<void> pumpAt(WidgetTester tester, Size size, double textScale, Widget child) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    tester.view.padding = const FakeViewPadding(top: 62 * 3, bottom: 34 * 3);
    addTearDown(tester.view.reset);
    final p = ProfileController(MockRepository())
      ..name = 'Alexandria'
      ..dob = DateTime(1990, 12, 10) // Sagittarius Sun, the longest sign name
      ..moonSign = 'Sagittarius';
    await tester.pumpWidget(ProfileScope(
      controller: p,
      child: MediaQuery(
        data: MediaQueryData.fromView(tester.view).copyWith(textScaler: TextScaler.linear(textScale)),
        child: MaterialApp(home: child),
      ),
    ));
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
  }

  // Load the bundled fonts once, so no font arrives mid-test and schedules a late relayout.
  testWidgets('fonts load from the app bundle', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Column(children: [
        for (final w in [FontWeight.w300, FontWeight.w400, FontWeight.w500, FontWeight.w600]) ...[
          Text('Aa', style: SitaraType.display(20, weight: w)),
          Text('Aa', style: SitaraType.body(14, weight: w)),
        ],
      ]),
    ));
    await tester.runAsync(() => GoogleFonts.pendingFonts().timeout(const Duration(seconds: 10)));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  for (final e in sizes.entries) {
    for (final scale in [1.0, 1.3, 1.6]) {
      testWidgets('final reveal fits ${e.key} at text ${scale}x', (tester) async {
        await pumpAt(tester, e.value, scale, const RevealScreen());
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300))); // traits load
        expect(find.textContaining('Sagittarius', findRichText: true), findsWidgets);
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 600)); // every line has faded in by 3.6 s
          expect(tester.takeException(), isNull);
        }
        await finish(tester); // stop before it moves on to Home
      });
      testWidgets('Sun reveal fits ${e.key} at text ${scale}x', (tester) async {
        final traits = _traits();
        await pumpAt(tester, e.value, scale,
            Scaffold(body: SunRevealStep(sign: 'Sagittarius', traits: traits, onBack: () {}, onNext: () {})));
        await tester.pump(const Duration(seconds: 3));
        expect(tester.takeException(), isNull);
        expect(find.text('Sagittarius'), findsOneWidget);
        await finish(tester);
      });
    }
  }
}
