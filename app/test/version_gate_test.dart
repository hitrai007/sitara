import 'package:flutter_test/flutter_test.dart';
import 'package:sitara/services/version_gate.dart';

void main() {
  test('isOlder compares three-part versions as numbers', () {
    expect(VersionGate.isOlder('0.9.5', '0.9.6'), isTrue);
    expect(VersionGate.isOlder('0.9.10', '0.9.6'), isFalse);
    expect(VersionGate.isOlder('0.9.6', '0.9.6'), isFalse);
    expect(VersionGate.isOlder('0.10.0', '1.0.0'), isTrue);
    expect(VersionGate.isOlder('garbage', '1.0.0'), isFalse);
  });
}
