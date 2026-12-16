import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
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

    testWidgets('the welcome screen says what the app does, with no consent line', (tester) async {
      await pump(tester, IntroStep(onBegin: () {}));
      expect(find.text('How is your day?'), findsOneWidget);
      expect(find.text('See how today is likely to feel, and the hour that suits you best.'), findsOneWidget);
      expect(find.text('Begin'), findsOneWidget);
      expect(find.textContaining('By continuing'), findsNothing);
      expect(LocalStore.instance.consentAt, isNull);
      await tester.pump(const Duration(seconds: 2)); // the words wait for the bindu
      await tester.pump(const Duration(seconds: 2));
    });

    const headline = 'See how today is likely to feel, and the hour that suits you best.';
    // Unseen while the stars gather, then the opacity of the rise.
    double seen(WidgetTester tester) {
      final fade = find.ancestor(of: find.text(headline), matching: find.byType(FadeTransition));
      final inIntro = find.descendant(of: find.byType(IntroStep), matching: fade);
      return inIntro.evaluate().isEmpty ? 0 : tester.widget<FadeTransition>(inIntro.first).opacity.value;
    }

    Future<void> run(WidgetTester tester, int ms) async {
      for (var t = 0; t < ms; t += 100) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets('the words arrive with the bindu, on the left under it (build 31)', (tester) async {
      await pump(tester, IntroStep(onBegin: () {}));
      await run(tester, 400);
      expect(seen(tester), 0, reason: '2.4 seconds in, the stars have not met yet');
      await run(tester, 2200);
      expect(seen(tester), 1);
      expect(tester.getTopLeft(find.text(headline)).dx, tester.getTopLeft(find.text('How is your day?')).dx);
    });

    testWidgets('a tap skips the wait, and does not press the unseen Begin (build 31)', (tester) async {
      var began = 0;
      await pump(tester, IntroStep(onBegin: () => began++));
      await tester.tapAt(tester.getCenter(find.text('Begin')));
      await run(tester, 2000);
      expect(began, 0);
      expect(seen(tester), 1);
      await tester.tap(find.text('Begin'));
      await run(tester, 500);
      expect(began, 1);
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
