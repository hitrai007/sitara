import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sitara/services/analytics.dart';

/// Build 1.0.4 (28) said "Version 1.0.1" in Settings and in its usage counts, because kAppVersion was
/// not raised with pubspec.yaml. This keeps the two in step.
void main() {
  test('the version the app shows and reports is the one in pubspec.yaml', () {
    final line = File('pubspec.yaml').readAsLinesSync().firstWhere((l) => l.startsWith('version:'));
    expect(kAppVersion, line.split(':')[1].trim().split('+').first);
  });
}
