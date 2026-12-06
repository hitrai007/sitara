import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// Runs before every test file (flutter_test picks this file up by name).
///
/// The app bundles Fraunces and Inter (`assets/google_fonts/`, v0.9.7). When a widget first uses one,
/// the font loads from the asset bundle and the engine announces "fonts changed", which schedules a
/// relayout. Inside a widget test that late callback fails the test ("an animation is still running
/// after the widget tree was disposed"). Loading every bundled weight once, before any test starts,
/// keeps that announcement out of the tests. Never fetch fonts from the network in tests either.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  const weights = [FontWeight.w300, FontWeight.w400, FontWeight.w500, FontWeight.w600];
  await GoogleFonts.pendingFonts([
    for (final w in weights) ...[GoogleFonts.fraunces(fontWeight: w), GoogleFonts.inter(fontWeight: w)],
  ]);
  await testMain();
}
