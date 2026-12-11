import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sitara/widgets/common.dart';
import 'package:sitara/widgets/pair_line.dart';
import 'package:sitara/widgets/pull_refresh.dart';
import 'package:sitara/widgets/starfield.dart';

// The rubber-band pull and the Today reveal (1.0.4, docs/pair-view.md section 4).
void main() {
  const size = Size(320, 26);

  group('the day line stretches like a rubber band (Line B)', () {
    test('both ends stay pinned at the screen edges, wherever the dot is', () {
      for (final f in [0.0, 0.2, 0.5, 0.8, 1.0]) {
        for (final d in [10.0, 48.0, 96.0, -8.0]) {
          expect(DayLine.at(size, 0, f, d), DayLine.rest(size, 0), reason: 'left end, f $f d $d');
          expect(DayLine.at(size, 1, f, d), DayLine.rest(size, 1), reason: 'right end, f $f d $d');
        }
      }
    });

    test('deepest under the dot, by the full stretch', () {
      for (final f in [0.3, 0.5, 0.7]) {
        final dot = DayLine.dot(size, f, 60);
        expect(dot.dy - DayLine.rest(size, f).dy, closeTo(60, 0.01));
        for (var t = 0.0; t <= 1; t += 0.05) {
          final lift = DayLine.at(size, t, f, 60).dy - DayLine.rest(size, t).dy;
          expect(lift, lessThanOrEqualTo(60.0001));
        }
      }
    });

    test('the ends leave their pins at an angle (not stiff and flat)', () {
      final near = DayLine.at(size, 0.02, 0.5, 60).dy - DayLine.rest(size, 0.02).dy;
      expect(near, greaterThan(60 * 0.02), reason: 'a flat start would barely move near the pin');
    });

    test('at a corner (11:30pm, 12:30am) the stretch glides in to 18% from the edge', () {
      expect(DayLine.peak(1.0, 0), 1.0);
      expect(DayLine.peak(1.0, 40), closeTo(0.82, 1e-9));
      expect(DayLine.peak(0.0, 40), closeTo(0.18, 1e-9));
      expect(DayLine.peak(0.0, -10), greaterThan(0), reason: 'the overshoot glides the same way, so ends stay pinned');
      expect(DayLine.peak(0.5, 40), 0.5, reason: 'away from the corners the dot stays where it is');
    });
  });

  test('the rubber gets harder the further you pull, and arms at about 100px', () {
    expect(bandStretch(0), 0);
    expect(bandStretch(50) - bandStretch(0), greaterThan(bandStretch(100) - bandStretch(50)));
    expect(bandStretch(1000), lessThan(PullToRefresh.maxStretch));
    expect(bandStretch(100), lessThan(PullToRefresh.armAt));
    expect(bandStretch(110), greaterThan(PullToRefresh.armAt));
  });

  testWidgets('pull: the content never moves past the top, the line stretches, and it snaps back with no pause',
      (tester) async {
    final state = PullState();
    var refreshed = 0;
    final controller = ScrollController();
    await tester.pumpWidget(MaterialApp(
      home: PullToRefresh(
        state: state,
        onRefresh: () async {
          refreshed++;
          return 'Still today\'s reading.';
        },
        child: ListView(
          controller: controller,
          physics: const TopBandPhysics(parent: AlwaysScrollableScrollPhysics()),
          children: [for (var i = 0; i < 40; i++) SizedBox(height: 60, child: Text('row $i'))],
        ),
      ),
    ));
    final g = await tester.startGesture(const Offset(200, 200));
    for (var i = 0; i < 20; i++) {
      await g.moveBy(const Offset(0, 10));
      await tester.pump();
    }
    expect(controller.offset, 0, reason: 'the page itself does not slide');
    expect(state.stretch.value, greaterThan(PullToRefresh.armAt));
    await g.up();
    // Straight back: no hold partway while the check runs.
    double? lowest;
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 25));
      lowest = lowest == null ? state.stretch.value : (state.stretch.value < lowest ? state.stretch.value : lowest);
    }
    expect(lowest, lessThan(1), reason: 'reaches its rest (and overshoots a little) within a second');
    await tester.pumpAndSettle();
    expect(state.stretch.value, closeTo(0, 0.5));
    expect(refreshed, 1);
    expect(state.line.value, isNotNull);
    await tester.pump(const Duration(seconds: 7));
    state.dispose();
  });

  testWidgets('a short pull springs back without refreshing', (tester) async {
    final state = PullState();
    var refreshed = 0;
    await tester.pumpWidget(MaterialApp(
      home: PullToRefresh(
        state: state,
        onRefresh: () async {
          refreshed++;
          return null;
        },
        child: ListView(
          physics: const TopBandPhysics(parent: AlwaysScrollableScrollPhysics()),
          children: [for (var i = 0; i < 40; i++) const SizedBox(height: 60)],
        ),
      ),
    ));
    final g = await tester.startGesture(const Offset(200, 200));
    await g.moveBy(const Offset(0, 30));
    await tester.pump();
    await g.moveBy(const Offset(0, 30));
    await tester.pump();
    expect(state.stretch.value, greaterThan(0));
    await g.up();
    await tester.pumpAndSettle();
    expect(state.stretch.value, closeTo(0, 0.5));
    expect(refreshed, 0);
    state.dispose();
  });

  group('Today reveal (1.0.4)', () {
    Widget host(Widget child, {required bool play}) => MaterialApp(
          home: RevealAfter(play: play, after: const Duration(milliseconds: 700), child: child),
        );
    double opacity(WidgetTester t) => t.widget<FadeTransition>(find.ancestor(of: find.text('Headline'), matching: find.byType(FadeTransition)).first).opacity.value;

    testWidgets('playing: a line waits until the reading shows, then rises (even if marked still)', (tester) async {
      await tester.pumpWidget(host(const FadeRise(still: true, delay: Duration(milliseconds: 250), child: Text('Headline')), play: true));
      await tester.pump(const Duration(milliseconds: 600));
      expect(opacity(tester), 0, reason: 'hidden behind the greeting: not started yet');
      await tester.pump(const Duration(milliseconds: 400)); // 1000ms: past 700 + 250
      await tester.pump(const Duration(milliseconds: 300));
      expect(opacity(tester), greaterThan(0));
      await tester.pumpAndSettle();
      expect(opacity(tester), 1);
    });

    testWidgets('already played: everything is simply there', (tester) async {
      await tester.pumpWidget(host(const FadeRise(delay: Duration(milliseconds: 250), child: Text('Headline')), play: false));
      expect(opacity(tester), 1);
    });
  });

  testWidgets('pair line: the meeting plays through, stretched and at rest, with no errors', (tester) async {
    final state = PullState();
    for (final now in [0.0, 0.33, 0.76, 1.0]) {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: PairLine(key: ValueKey(now), now: now, hourFrom: 0.73, hourTo: 0.80, past: now > 0.9, meet: true, pull: state),
        ),
      ));
      for (var i = 0; i < 25; i++) {
        state.stretch.value = i.isEven ? 40 : 0;
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(tester.takeException(), isNull);
    }
    state.stretch.value = 0;
    await tester.pumpWidget(const SizedBox());
    state.dispose();
  });
}
