import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sitara/data/models.dart';
import 'package:sitara/features/people/invite_compose.dart';

/// The "Find our hour" link preview card in its three states (v0.9.7). The bug it guards: late in
/// the day on a fresh install there was no hour, and the card showed only "You ?".
void main() {
  Future<void> card(WidgetTester t, ({String when, TimeWindow hour, String city})? mine, {bool askTime = false}) async {
    await t.pumpWidget(MaterialApp(
      home: Scaffold(body: Center(child: InviteCardImage(width: 360, from: 'Richa Rai', mine: mine, askTime: askTime))),
    ));
    await t.pump();
  }

  const hour = TimeWindow('2026-12-07T09:40:00+05:30', '2026-12-07T10:35:00+05:30');

  testWidgets('an hour today: both rows', (t) async {
    await card(t, (when: 'today', hour: hour, city: 'Pune'));
    expect(find.text('OUR HOUR TODAY'), findsOneWidget);
    expect(find.text('Richa'), findsOneWidget);
    expect(find.text('9:40am'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);
    expect(find.text('?'), findsOneWidget);
  });

  testWidgets('an hour tomorrow: both rows, tomorrow title', (t) async {
    await card(t, (when: 'tomorrow', hour: hour, city: 'Pune'));
    expect(find.text('OUR HOUR TOMORROW'), findsOneWidget);
    expect(find.text('Richa'), findsOneWidget);
    expect(find.text('9:40am'), findsOneWidget);
  });

  testWidgets('no hour: a whole card, never a lone "You ?"', (t) async {
    await card(t, null);
    expect(find.text('FIND OUR HOUR'), findsOneWidget);
    expect(find.text('The hour that suits us both'), findsOneWidget);
    expect(find.text('?'), findsNothing);
    expect(find.text('You'), findsNothing);
    await card(t, null, askTime: true);
    expect(find.text('Needs your birth time'), findsOneWidget);
  });
}
