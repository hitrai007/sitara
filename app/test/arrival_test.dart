import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sitara/content/pairs.dart';
import 'package:sitara/core/greeting.dart';
import 'package:sitara/core/theme.dart';
import 'package:sitara/data/models.dart';
import 'package:sitara/data/repository.dart';
import 'package:sitara/features/home/home_screen.dart';
import 'package:sitara/features/people/friend_screen.dart';
import 'package:sitara/services/local_store.dart';
import 'package:sitara/state/profile.dart';
import 'package:sitara/widgets/common.dart';
import 'package:sitara/widgets/launch_mark.dart';
import 'package:sitara/widgets/starfield.dart';

// How Today arrives (1.0.0, docs/HANDBOOK.md 8.3).

NatalChart _chart({String? moon, List<String>? options}) => NatalChart(
      userId: 'u',
      timePrecision: moon == null ? TimePrecision.unknown : TimePrecision.exact,
      sunSignTropical: 'Leo',
      moonSign: moon,
      moonNakshatra: null,
      moonSignOptions: options,
      lagnaSign: null,
    );

Widget _less(Widget child) => MediaQuery(
      data: const MediaQueryData(size: Size(400, 800), reduceMotion: true),
      child: Directionality(textDirection: TextDirection.ltr, child: child),
    );

Future<ProfileController> _home(WidgetTester tester, Map<String, Object> stored) async {
  tester.view.physicalSize = const Size(412 * 3, 915 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  rootBundle.clear(); // a cached load from the last test never finishes in this one
  SharedPreferences.setMockInitialValues(stored);
  await tester.runAsync(LocalStore.load);
  final p = ProfileController(MockRepository())
    ..personaId = MockRepository.personasWithTime.first
    ..name = 'Hitesh Rai'
    ..mockDate = '2026-12-02'
    ..debugMinutes = 5 * 60; // everything in the day is still ahead
  await tester.pumpWidget(ProfileScope(
    controller: p,
    child: MaterialApp(
      theme: buildSitaraTheme(),
      builder: (_, child) => LaunchMark(child: child!),
      home: const HomeScreen(),
    ),
  ));
  for (var i = 0; i < 10 && find.byType(DayArc).evaluate().isEmpty; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
  }
  return p;
}

void main() {
  test('plain hello: two lines per part of the day, one per day, first name only', () {
    final d1 = DateTime.utc(2026, 12, 7), d2 = DateTime.utc(2026, 12, 8);
    Set<String> both(int h, [String first = 'Hitesh']) =>
        {plainHello(first, h * 60, d1).line, plainHello(first, h * 60, d2).line};
    expect(both(4), {'Good morning, Hitesh', 'Morning, Hitesh'});
    expect(both(12), {'Good afternoon, Hitesh', 'Hello, Hitesh'});
    expect(both(17), {'Good evening, Hitesh', 'Evening, Hitesh'});
    expect(both(22), {'Good evening, Hitesh', 'Evening, Hitesh'});
    expect(both(23), {'Hi, Hitesh'});
    expect(both(19, ''), {'Good evening', 'Evening'});
    expect(both(2, ''), {'Hello'});
    // The same all morning, and the night does not change its line at midnight.
    expect(plainHello('A', 5 * 60, d1).line, plainHello('A', 11 * 60 + 59, d1).line);
    expect(plainHello('A', 23 * 60 + 59, d1).line, plainHello('A', 0, d2).line);
  });

  test('your Moon sign on "You and Riya" is never made up', () {
    expect(myMoonSign('Pisces', _chart(moon: 'Pisces')), (sign: 'Pisces', sure: true));
    expect(myMoonSign(null, _chart(moon: 'Cancer')), (sign: 'Cancer', sure: true));
    expect(myMoonSign(null, _chart(options: ['Virgo', 'Libra'])), (sign: 'Virgo', sure: false));
    expect(myMoonSign(null, null), (sign: '', sure: false));
    expect(pairLine('', 'Cancer'), isNotEmpty);
  });

  test("someone else's good hour lines carry their name, never {name}", () {
    const w = {'start': '2026-12-08T18:31:00+05:30', 'end': '2026-12-08T19:39:00+05:30'};
    final r = Reading.fromJson({
      'user_id': 'person',
      'date': '2026-12-07',
      'home': {
        'headline': 'x',
        'parts': <Object>[],
        'window_lines': {'best': {...w, 'text': "{name}'s good hour today."}},
        'tomorrow': {...w, 'text': "{name}'s good hour tomorrow."},
      },
    }).personalised('Riya');
    expect(r.v5!.tomorrow!.text, "Riya's good hour tomorrow.");
    expect(r.best!.text, "Riya's good hour today.");
  });

  testWidgets('the dot waits while you are away, then glides to now in half a second', (tester) async {
    var f = 0.2;
    await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
            data: const MediaQueryData(), child: DayArc(fraction: () => f, color: SitaraColors.dusk))));
    double at() => tester.widget<TweenAnimationBuilder<double>>(find.byType(TweenAnimationBuilder<double>)).tween.end!;
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    f = 0.8;
    for (final s in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pump();
    expect(at(), 0.2);
    await tester.pump(SitaraMotion.glideWait);
    expect(at(), 0.8);
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pump();
    await tester.pump(SitaraMotion.glide + const Duration(milliseconds: 20));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Reduce Motion on iPhone: a short fade with no rise', (tester) async {
    await tester.pumpWidget(_less(const FadeRise(delay: Duration(seconds: 1), child: Text('hi'))));
    final slide = find.descendant(of: find.byType(FadeRise), matching: find.byType(SlideTransition));
    expect(tester.widget<SlideTransition>(slide).position.value, Offset.zero);
    await tester.pump();
    await tester.pump(SitaraMotion.reduced);
    final fade = find.descendant(of: find.byType(FadeRise), matching: find.byType(FadeTransition));
    expect(tester.widget<FadeTransition>(fade).opacity.value, 1);
  });

  testWidgets('the launch mark leaves when the screen is ready, or after 2 seconds', (tester) async {
    final mark = find.descendant(of: find.byType(LaunchMark), matching: find.byType(AnimatedOpacity));
    Widget app(Key k) => _less(LaunchMark(key: k, child: const SizedBox.expand()));
    await tester.pumpWidget(app(const Key('a')));
    expect(LaunchMark.covering, isTrue);
    LaunchMark.ready();
    await tester.pump();
    await tester.pump();
    await tester.pump(SitaraMotion.reduced + const Duration(milliseconds: 20));
    await tester.pump();
    expect(mark, findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app(const Key('b')));
    await tester.pump(const Duration(milliseconds: 1900));
    expect(LaunchMark.covering, isTrue);
    await tester.pump(const Duration(milliseconds: 100));
    expect(LaunchMark.covering, isFalse);
    await tester.pump();
    await tester.pump(SitaraMotion.reduced + const Duration(milliseconds: 20));
    await tester.pump();
    expect(mark, findsNothing);
  });

  testWidgets('home greets you by first name on your own day', (tester) async {
    await _home(tester, {'visits': 3});
    // 5am on a slower mock day, the slow part still ahead: the greeting notices it (1.0.2).
    expect(find.text('No rush today, Hitesh'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('greeting first: the reading follows the greeting after the launch mark (1.0.2)', (tester) async {
    await _home(tester, {'visits': 3});
    double later() => tester.widget<SliverAnimatedOpacity>(find.byType(SliverAnimatedOpacity).first).opacity;
    expect(find.text('No rush today, Hitesh'), findsOneWidget);
    expect(later(), 0); // the greeting is there; the rest waits
    await tester.pump(SitaraMotion.arrive + SitaraMotion.greetingBeat + const Duration(milliseconds: 50));
    expect(later(), 1);
    // A rebuild a minute later never plays it again.
    await tester.pump(const Duration(minutes: 1));
    expect(later(), 1);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  for (final on in [false, true]) {
    testWidgets('the daily note card ${on ? 'stays away when the note is already on' : 'shows when the note is off'}',
        (tester) async {
      final p = await _home(tester, {'visits': 3, 'note_on': on});
      await tester.pump(const Duration(seconds: 3));
      for (var i = 0; i < 6; i++) {
        await tester.dragFrom(const Offset(200, 700), const Offset(0, -300));
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(p.notifyAskedThisSession, !on);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });
  }
}
