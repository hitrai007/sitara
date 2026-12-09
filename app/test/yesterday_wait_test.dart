// Yesterday on day one (1.0.2, build 24; HANDBOOK 8.3): the tab asks the server for yesterday's
// reading instead of saying "Your first day with Sitara is today" while it is on its way.
import 'package:flutter_test/flutter_test.dart';
import 'package:sitara/services/engine.dart';

void main() {
  const fast = Duration(milliseconds: 1);

  test('a reading already on the phone needs no call', () async {
    var calls = 0;
    final ok = await waitForReading(has: () => true, fetch: () async => ++calls > 0, keepTrying: true, every: fast);
    expect(ok, isTrue);
    expect(calls, 0);
  });

  test('an older account asks the server once, even when it is not there', () async {
    var calls = 0;
    final ok = await waitForReading(has: () => false, fetch: () async => ++calls > 0, keepTrying: false, every: fast);
    expect(ok, isFalse);
    expect(calls, 1);
  });

  test('a brand-new account keeps asking until the backfill lands', () async {
    var calls = 0;
    final ok = await waitForReading(
        has: () => calls >= 3, fetch: () async => ++calls > 0, keepTrying: true, every: fast, upTo: const Duration(seconds: 5));
    expect(ok, isTrue);
    expect(calls, 3);
  });

  test('offline gives up at once instead of waiting', () async {
    var calls = 0;
    final ok = await waitForReading(has: () => false, fetch: () async {
      calls++;
      return false; // the server could not be reached
    }, keepTrying: true, every: fast);
    expect(ok, isFalse);
    expect(calls, 1);
  });

  test('it stops after the wait runs out', () async {
    var calls = 0;
    final ok = await waitForReading(
        has: () => false, fetch: () async => ++calls > 0, keepTrying: true, every: const Duration(milliseconds: 10), upTo: const Duration(milliseconds: 60));
    expect(ok, isFalse);
    expect(calls, inInclusiveRange(2, 10));
  });

  test('the wait is short and only for new accounts', () {
    expect(Engine.yesterdayWait, const Duration(seconds: 30));
    expect(Engine.newAccountFor, const Duration(minutes: 10));
  });
}
