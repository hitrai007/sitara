import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sitara/core/theme.dart';
import 'package:sitara/data/repository.dart';
import 'package:sitara/features/onboarding/birth_steps.dart';
import 'package:sitara/features/onboarding/intro_step.dart';
import 'package:sitara/features/people/friend_screen.dart';
import 'package:sitara/features/people/invite_consent.dart';
import 'package:sitara/features/settings/note_time_sheet.dart';
import 'package:sitara/services/local_store.dart';
import 'package:sitara/services/person_days.dart';
import 'package:sitara/state/profile.dart';

/// The 1.0.5 fixes (docs/NEXT-BUILD.md, 1.0.5): friends who delete their data or join again, the
/// pair line's glow, and the welcome screen with consent on the birth date screen.
void main() {
  setUp(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    await LocalStore.load();
  });

  Person person({String name = 'Richa', DateTime? dob, bool timeKnown = false, bool joined = false, String? code}) =>
      Person(
        id: 'p-$name',
        name: name,
        dob: dob ?? DateTime(1988, 11, 2),
        timeMode: timeKnown ? BirthTimeMode.exact : BirthTimeMode.unknown,
        birthTime: timeKnown ? const TimeOfDay(hour: 10, minute: 0) : null,
        personaId: 'x',
        joined: joined,
        inviteCode: code,
      );

  Map<String, dynamic> link(String code, {String name = 'Richa', String dob = '1988-11-02', String? at}) => {
        'code': code,
        'invitee_name': name,
        'invitee_details': {'dob': dob},
        if (at != null) 'joined_at': at,
      };

  group('fix 4: the pair line glow', () {
    test('a friend added with a birth time gets the glow, like one who joined', () {
      expect(pairLineHasHour(person(timeKnown: true), joined: false, hasHour: true), isTrue);
      expect(pairLineHasHour(person(), joined: true, hasHour: true), isTrue);
    });
    test('no birth time and not joined: no glow; and never without an hour', () {
      expect(pairLineHasHour(person(), joined: false, hasHour: true), isFalse);
      expect(pairLineHasHour(person(timeKnown: true), joined: true, hasHour: false), isFalse);
    });
  });

  group('fix 1: a friend who deleted their data', () {
    test('goes back to "added by you" when the server says the link is gone', () {
      final p = ProfileController(MockRepository());
      final f = person(joined: true, code: 'abc');
      p.update((p) => p.addPerson(f));
      PersonDays.settleLink(p, f, PersonDays.fromJson({'link_gone': true}));
      expect(f.joined, isFalse);
      expect(f.inviteCode, 'abc', reason: 'kept, so a re-join on the same link marks them joined again');
    });
    test('a missing chart alone (linked false) does not unlink them', () {
      final p = ProfileController(MockRepository());
      final f = person(joined: true, code: 'abc');
      p.update((p) => p.addPerson(f));
      PersonDays.settleLink(p, f, PersonDays.fromJson({'linked': false}));
      expect(f.joined, isTrue);
    });
  });

  group('fix 2: the same friend joining again from a new link', () {
    test('found by first name (any case) and birth date', () {
      final richa = person(joined: true, code: 'old');
      final people = [person(name: 'Asha'), richa];
      expect(sameFriend(people, link('new', name: ' richa ')), richa);
      expect(sameFriend(people, link('new', dob: '1990-01-01')), isNull);
      expect(sameFriend(people, link('new', name: 'Riya')), isNull);
      expect(sameFriend(people, {'code': 'x', 'invitee_name': 'Richa'}), isNull, reason: 'no birth date: no match');
    });
    test('the newest link wins, so the old account never takes them back', () {
      final newer = link('new', at: '2026-12-15T10:00:00Z');
      final older = link('old', at: '2026-12-01T10:00:00Z');
      expect(joinedLater(newer, older), isTrue);
      expect(joinedLater(older, newer), isFalse);
      expect(joinedLater(older, null), isTrue, reason: 'their current link is gone: move');
    });
  });

  group('welcome screen and consent (1.0.5)', () {
    Future<void> pump(WidgetTester tester, Widget child) async {
      await tester.pumpWidget(ProfileScope(
        controller: ProfileController(MockRepository()),
        child: MaterialApp(home: Scaffold(body: child)),
      ));
      await tester.pump(const Duration(seconds: 2));
    }

    const headline = 'How is your day?';
    const line1 = 'See how today is likely to feel,';
    const line2 = 'and the hour that suits you best.';

    // How visible a piece of the screen is right now: 0 while it waits its turn, 1 once it has arrived.
    double seen(WidgetTester tester, String text) => tester
        .widgetList<Opacity>(find.ancestor(of: find.text(text), matching: find.byType(Opacity)))
        .fold(1.0, (v, o) => v * o.opacity);
    List<double> all(WidgetTester tester) => [for (final t in [headline, line1, line2, 'Begin']) seen(tester, t)];

    Future<void> run(WidgetTester tester, int ms) async {
      for (var t = 0; t < ms; t += 50) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    void phone(WidgetTester tester, [Size size = const Size(390, 844)]) {
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
    }

    testWidgets('the welcome screen says what the app does, with no consent line', (tester) async {
      phone(tester);
      await pump(tester, IntroStep(onBegin: () {}));
      await run(tester, 5200);
      expect(all(tester), [1, 1, 1, 1]);
      expect(find.textContaining('By continuing'), findsNothing);
      expect(LocalStore.instance.consentAt, isNull);
    });

    testWidgets('one thing at a time: stars, headline, line 1, line 2, Begin (build 31)', (tester) async {
      phone(tester);
      await pump(tester, IntroStep(onBegin: () {})); // 2.0 s
      await run(tester, 800); // 2.8 s
      expect(all(tester), [0, 0, 0, 0], reason: 'only the wordmark and the stars before the bindu forms');
      await run(tester, 1250); // 4.05 s
      expect(all(tester), [1, 0, 0, 0]);
      await run(tester, 750); // 4.8 s
      expect(seen(tester, line1), greaterThan(0.8));
      expect(all(tester).sublist(2), [0, 0]);
      await run(tester, 1000); // 5.8 s
      expect(seen(tester, line2), greaterThan(0.9));
      expect(seen(tester, 'Begin'), 0);
      await run(tester, 1250);
      expect(all(tester), [1, 1, 1, 1]);
    });

    testWidgets('the question is the headline; the promise is smaller, in two lines on the left (build 31)',
        (tester) async {
      phone(tester);
      await pump(tester, IntroStep(onBegin: () {}));
      await run(tester, 5200);
      TextStyle style(String t) => tester.widget<Text>(find.text(t)).style!;
      expect(style(headline).fontSize, closeTo(390 * 0.084, 0.01));
      expect(style(headline).color, SitaraColors.ink);
      for (final l in [line1, line2]) {
        expect(style(l).fontSize, closeTo(390 * 0.051, 0.01));
        expect(style(l).color, SitaraColors.inkSoft);
        expect(tester.getTopLeft(find.text(l)).dx, tester.getTopLeft(find.text(headline)).dx);
      }
      expect(tester.getTopLeft(find.text(line2)).dy, greaterThanOrEqualTo(tester.getBottomLeft(find.text(line1)).dy));
    });

    testWidgets('a tap skips to the end, and does not press the unseen Begin (build 31)', (tester) async {
      phone(tester);
      var began = 0;
      await pump(tester, IntroStep(onBegin: () => began++));
      await tester.tapAt(tester.getCenter(find.text('Begin')));
      await run(tester, 700);
      expect(began, 0);
      expect(all(tester), [1, 1, 1, 1]);
      await tester.tap(find.text('Begin'));
      await run(tester, 500);
      expect(began, 1);
    });

    testWidgets('Reduce Motion shows the end state at once (build 31)', (tester) async {
      phone(tester);
      await tester.pumpWidget(ProfileScope(
        controller: ProfileController(MockRepository()),
        child: MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(size: Size(390, 844), disableAnimations: true),
            child: Scaffold(body: IntroStep(onBegin: () {})),
          ),
        ),
      ));
      expect(all(tester), [1, 1, 1, 1]);
      await run(tester, 500);
    });

    testWidgets('an invite keeps its own words, in the same order, and fits a small phone (build 31)', (tester) async {
      phone(tester, const Size(360, 640));
      LocalStore.instance.pendingInvite = 'invite=abcd1234&from=Riya';
      addTearDown(() => LocalStore.instance.pendingInvite = null);
      await pump(tester, IntroStep(onBegin: () {}));
      await run(tester, 800);
      expect(seen(tester, headline), 0);
      expect(seen(tester, 'Riya wants to find your shared hour'), 0);
      await run(tester, 1250);
      expect(seen(tester, headline), 1);
      expect(seen(tester, 'What the day ahead is like,\nand when it turns.'), 0);
      await run(tester, 3200);
      expect(seen(tester, "Riya won't see your birth time."), 1);
      expect(find.text(line1), findsNothing);
    });

    testWidgets('the birth date screen carries the consent line under Continue', (tester) async {
      await pump(tester, DobStep(onBack: () {}, onNext: () {}));
      expect(find.textContaining('By continuing, you agree that your birth details are kept', findRichText: true),
          findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
    });
  });

  group('fix 6: the good-hour note option', () {
    testWidgets('the time sheet offers the good hour, and saves the choice', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.6;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ProfileScope(
        controller: ProfileController(MockRepository()),
        child: const MaterialApp(home: Scaffold(body: NoteTimeSheet())),
      ));
      expect(LocalStore.instance.noteMode, 'time');
      await tester.tap(find.text('When my good hour starts'));
      await tester.pump();
      expect(find.byType(ListWheelScrollView), findsNothing, reason: 'no clock to pick for the good hour');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(LocalStore.instance.noteMode, 'hour');
    });
  });
}
