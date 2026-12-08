import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sitara/data/models.dart';
import 'package:sitara/features/home/reading_v5.dart';

// In the evening Today keeps its own good hour (1.0.1, docs/HANDBOOK.md 8.3, Hours).

const _date = '2026-12-08';
const _best = WindowLine(TimeWindow('${_date}T14:55:00+05:30', '${_date}T15:48:00+05:30'), 'Good for paperwork.');

void main() {
  Future<int> show(WidgetTester t,
      {required String state, WindowLine? best = _best, int now = 20 * 60, String whose = 'Your', bool timeKnown = true}) async {
    var taps = 0;
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: HoursBlockV5(
            state: state, best: best, avoid: null, nowMinutes: now, date: _date,
            whose: whose, timeKnown: timeKnown, onTomorrow: () => taps++),
      ),
    ));
    if (find.text('See tomorrow').evaluate().isNotEmpty) await t.tap(find.text('See tomorrow'));
    return taps;
  }

  testWidgets('evening: the hour as past, and See tomorrow opens the tab', (t) async {
    expect(await show(t, state: 'after'), 1);
    expect(find.text('Your good hour was 2:55 to 3:48pm.'), findsOneWidget);
  });

  testWidgets("someone else, and no birth time", (t) async {
    await show(t, state: 'after', whose: "Riya's", timeKnown: false);
    expect(find.text("Riya's good window was 2:55 to 3:48pm."), findsOneWidget);
  });

  testWidgets('no good hour: only the link, and only from 5pm', (t) async {
    expect(await show(t, state: 'before', best: null), 1);
    expect(find.textContaining('was'), findsNothing);
    expect(await show(t, state: 'before', best: null, now: 12 * 60), 0);
  });

  testWidgets('before 5pm nothing changes', (t) async {
    expect(await show(t, state: 'after_day', now: 16 * 60), 0);
    expect(find.text('Good hour, earlier'), findsOneWidget);
  });
}
