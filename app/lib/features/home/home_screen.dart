import 'dart:convert';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/greeting.dart';
import '../../core/theme.dart';
import '../../core/time_format.dart';
import '../../core/zodiac.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../state/profile.dart';
import '../../widgets/common.dart';
import '../../widgets/launch_mark.dart';
import 'package:url_launcher/url_launcher.dart';

import '../people/day_for_sheet.dart';
import '../people/details_form.dart';
import '../settings/settings_sheet.dart';
import 'home_widgets.dart';
import 'reading_v5.dart';
import 'ask_sitara.dart';
import 'good_wish.dart';
import 'greeting_line.dart';
import '../people/invite_compose.dart';
import '../people/friend_screen.dart' show HourTogetherBlock;
import '../onboarding/onboarding_flow.dart';
import '../../services/account_gone.dart';
import '../../services/analytics.dart';
import '../../services/invites.dart';
import '../people/invite_consent.dart';
import '../../services/local_store.dart';
import '../../services/version_gate.dart';
import '../../services/engine.dart';
import '../../services/person_days.dart';
import '../../services/push.dart';
import '../settings/note_time_sheet.dart';
import 'engine_consent.dart';
import '../../widgets/starfield.dart';
import '../../widgets/pull_refresh.dart';
import '../../core/refresh_lines.dart';

/// Home (D22, D23, D35): headline big, fuller reading below by scrolling, then "What can you do"
/// and "Why this" expanding in place. One screen, one gesture.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.firstReading = false});
  final bool firstReading;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

/// Where the user is relative to the good hour, by the city's clock right now.
enum HourState { before, during, after }

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final _scroll = ScrollController();
  final _pull = PullState(); // pull to refresh (1.0.3)
  final _remedyKey = GlobalKey();
  // Sections of the reading, for "how far down did people read" (analytics, counts only).
  final _sections = {for (final s in kReadSections) s: GlobalKey()};
  static bool _startedLogged = false;
  Future<(Reading, DailyContext, NatalChart)>? _data;
  String? _loadedKey;
  bool _showNotifyAsk = false;
  // The one-time "Your daily note is ready" card for people who said yes to the old card.
  bool _readyCard = false;
  // Yesterday (-1), today (0) or tomorrow (1). Nothing further either way (Hitesh, 3 Dec 2026).
  int _day = 0;

  String _baseDate(ProfileController p) => Engine.servesSelf(p)
      ? Engine.instance!.cityToday()
      : p.mockDate ?? MockRepository.mockDateFor(DateTime.now());

  /// The date for a day offset, or null when there is no reading for it. Real engine: all three
  /// days are always open. Yesterday with no reading says why (first day, or offline); Tomorrow is
  /// written when it is tapped, at any hour (v0.9.3). Preview data covers 1 to 7 Dec.
  String? _dateAt(ProfileController p, int d) {
    final date = shiftContractDate(_baseDate(p), d);
    if (Engine.servesSelf(p)) return date;
    return MockRepository.mockDates.contains(date) ? date : null;
  }

  bool _loading = false;

  String? _viewKey; // what the screen was last asked to show
  String? _settledKey; // the last one that finished loading, with a reading or an error
  // The reading arrives as one piece (fresh start, new day) instead of line by line (the first
  // reading after onboarding, changing tab or person). 1.0.0.
  bool _whole = false;
  String? _wroteKey; // the view last shown as "Writing your day" with the greeting (1.0.2)
  static int _arrivals = 0;
  String? _landedKey;
  int _arrival = 0; // bumps on each new view, and when a day being written lands (greeting first)

  /// The top of your own Today while it is being written (greeting first, 1.0.2): the day switch,
  /// the arc and the greeting, in the same places as on the reading, so nothing moves when it lands.
  /// The mood is not known yet, so the greeting is never "No rush today" here; the same choice then
  /// stays when the reading arrives.
  Widget _writingHeader(ProfileController p) {
    final date = _dateAt(p, 0)!;
    final minutes = Engine.instance!.cityMinutes();
    final hour = (Engine.instance!.facts[date]?['good_hour'] as Map?)?.cast<String, dynamic>();
    final now = DateTime.now();
    final inHour = hour != null &&
        DateTime.parse(hour['start'] as String).isBefore(now) &&
        DateTime.parse(hour['end'] as String).isAfter(now);
    final g = greetingNow(
      name: p.name,
      dob: p.dob,
      minutes: minutes,
      today: DateTime.parse(date),
      readingKnown: false,
      inGoodHour: inHour,
    );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _TopBar(day: _day, onDay: _setDay, hasDay: (d) => _dateAt(p, d) != null),
      const SizedBox(height: 18),
      DayArc(fraction: () => (Engine.instance!.cityMinutes() - 6 * 60) / (16 * 60)),
      const SizedBox(height: 26),
      Row(children: [
        Flexible(child: GreetingText(g)),
        const SizedBox(width: 4),
        const Icon(Icons.expand_more_rounded, size: 18, color: SitaraColors.muted),
        const SizedBox(height: 40), // the share button's height on the reading, so nothing moves
      ]),
    ]);
  }

  /// Once a minute while the app is open: the words that follow the clock (greeting, headline, NOW)
  /// keep up, and at midnight in the city the screen moves to the new day by itself (1.0.0).
  Timer? _minute;
  void _everyMinute() {
    final s = WidgetsBinding.instance.lifecycleState;
    if (!mounted || (s != null && s != AppLifecycleState.resumed)) return;
    final p = ProfileScope.read(context);
    if (Engine.servesSelf(p) && _shownBase != null && _shownBase != _baseDate(p)) {
      unawaited(Engine.instance!.opened(source: 'open'));
    }
    setState(() {}); // build() goes to Today when the date has changed
  }

  /// New data from the server (a pull after opening, or a rewritten day): load again.
  void _onEngine() {
    if (!_loading && mounted) setState(() => _loadedKey = null);
  }

  /// No connection (error plan, 6 Dec 2026): try again by itself every 20 seconds until a call
  /// works, so the reading appears as soon as the phone is back online, with no tap needed.
  Timer? _retry;
  void _onTrouble() {
    if (!mounted) return;
    final offline = Engine.instance?.trouble.value == 'offline';
    if (offline && _retry == null) {
      _retry = Timer.periodic(const Duration(seconds: 20), (_) {
        if (mounted && !_loading) setState(() => _loadedKey = null);
      });
    } else if (!offline) {
      _retry?.cancel();
      _retry = null;
    }
    setState(() {});
  }

  void _onSaveFailed() {
    final e = Engine.instance;
    if (e == null || !e.saveFailed.value || !mounted) return;
    e.saveFailed.value = false;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: SitaraColors.ink,
      content: Text('We could not save that just now. Your details are safe on this phone, and we will try again.',
          style: SitaraType.body(14, color: SitaraColors.paper)),
    ));
  }

  void _setDay(int d) {
    if (d < -1 || d > 1 || d == _day) return;
    if (_dateAt(ProfileScope.read(context), d) == null) return;
    HapticFeedback.selectionClick();
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() {
      _day = d;
      _showNotifyAsk = false;
    });
  }

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_maybeAskForNotifications);
    _scroll.addListener(_logDepth);
    if (!_startedLogged) {
      _startedLogged = true;
      Analytics.started();
    }
    Engine.instance?.generation.addListener(_onEngine);
    Engine.instance?.trouble.addListener(_onTrouble);
    Engine.instance?.saveFailed.addListener(_onSaveFailed);
    AccountGone.cleared.addListener(_onAccountGone);
    WidgetsBinding.instance.addObserver(this);
    _minute = Timer.periodic(const Duration(minutes: 1), (_) => _everyMinute());
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final p = ProfileScope.read(context);
      if (Engine.on && !Engine.servesSelf(p) && p.onboarded && LocalStore.instance.consentAt == null) {
        await showEngineConsent(context);
      } else if (Engine.servesSelf(p) && Engine.instance!.hasToday) {
        // Every open tells the server, and quietly picks up tomorrow or a rewritten day. With no
        // day on the phone yet, loading it below is the open signal instead.
        unawaited(Engine.instance!.opened(source: _openSource()));
      }
      unawaited(VersionGate.check());
      if (mounted) await _friendLoop();
      if (mounted) _maybeNoteReady();
      if (mounted) {
        final p = ProfileScope.read(context);
        Analytics.once('people', 'people_count', {
          'count': p.people.length.clamp(0, 50),
          'with_time': p.people.where((f) => f.timeKnown() || f.joined).length.clamp(0, 50),
          'on_today': p.onToday.length,
        });
        _logDepth();
      }
    });
    InviteService.linkArrived.addListener(_onInviteLink);
  }

  /// The account was deleted (services/account_gone.dart): back to the start screen.
  Future<void> _onAccountGone() async {
    if (!mounted) return;
    final p = ProfileScope.read(context);
    final nav = Navigator.of(context, rootNavigator: true);
    p.reset();
    await LocalStore.instance.clearAll(); // in case an open screen saved the old profile meanwhile
    unawaited(p.auth.ensureAnonymousSession());
    nav.pushAndRemoveUntil(MaterialPageRoute<void>(builder: (_) => const OnboardingFlow()), (_) => false);
  }

  bool _askingInvite = false;

  /// An invite link opened the app while it was running: ask now, not on the next open.
  void _onInviteLink() {
    if (mounted && ProfileScope.read(context).onboarded) _friendLoop();
  }

  /// v0.7.0 friend loop, on opening the day:
  /// 1. Arrived from someone's link: ask once whether to share good hours with them.
  /// 2. Someone joined from your link: their real details replace the ones you typed.
  Future<List<String>> _friendLoop({bool quiet = false}) async {
    final p = ProfileScope.read(context);
    final store = LocalStore.instance;
    final pending = store.pendingInvite;
    if (pending != null && !_askingInvite) {
      _askingInvite = true; // never two consent sheets at once
      final inv = InviteService.parse(pending);
      if (inv != null) await showInviteConsent(context, inv.code, inv.from);
      store.pendingInvite = null;
      _askingInvite = false;
    }
    final links = await InviteService.joined();
    if (!mounted || links.isEmpty) return const [];
    final newly = <String>[];
    p.update((p) {
      for (final l in links) {
        var f = p.people.where((x) => x.inviteCode == l['code']).firstOrNull;
        // The same friend joining again from a new link after reinstalling Sitara (1.0.5): match them
        // by name and birth date and move them to the newer link, so they are not listed twice. An
        // older link of theirs (the account before the reinstall) is skipped.
        if (f == null) {
          final same = sameFriend(p.people, l);
          if (same != null) {
            final current = links.where((x) => x['code'] == same.inviteCode).firstOrNull;
            if (!joinedLater(l, current)) continue;
            same.inviteCode = l['code'] as String?;
            same.joined = false; // take the details from the new link below
            f = same;
          }
        }
        if (f == null) {
          // Joined from a "Find our hour" invite, sent before this person was on the phone
          // (6 Dec 2026): add them now. Removed people's invites are deleted on the server, so an
          // unmatched link is always a new friend.
          f = Person(
            id: 'p${DateTime.now().microsecondsSinceEpoch}${newly.length}',
            name: l['invitee_name'] as String? ?? 'Your friend',
            dob: DateTime(1995, 1, 15),
            timeMode: BirthTimeMode.unknown,
            personaId: MockRepository.personasWithTime.last,
            inviteCode: l['code'] as String?,
          );
          p.addPerson(f);
        }
        if (f.joined) continue;
        applyDetails(f, l['invitee_name'] as String, (l['invitee_details'] as Map).cast<String, dynamic>());
        f.joined = true;
        newly.add(f.name);
      }
    });
    // Said in the greeting's place under the arc (1.0.3), like every pull-to-refresh line. A pull
    // says it itself, so it passes quiet.
    if (newly.isNotEmpty && mounted && !quiet) _pull.say(joinedLine(newly));
    return newly;
  }

  /// Pull to refresh on Home (1.0.3, docs/pair-view.md section 4): really checks for a friend who
  /// joined, a new day, readings and (on someone's day) their day again, then says one line.
  Future<String?> _onPull(RefreshSpot spot, String name) async {
    final p = ProfileScope.read(context);
    String quiet() => RefreshTalk.instance.next(
        spot: spot, visit: LocalStore.instance.openSerial, dayNumber: DateTime.now().difference(DateTime(2026)).inDays, name: name);
    if (!Engine.servesSelf(p)) return quiet();
    final e = Engine.instance!;
    final wasOffline = e.trouble.value == 'offline';
    final active = p.activePerson;
    if (active != null) PersonDays.forget(active, fallbackCity: p.currentPlace);
    final r = await Future.wait<Object>([_friendLoop(quiet: true), e.pull()]);
    if (!mounted) return null;
    final joined = r[0] as List<String>;
    final changed = r[1] as bool;
    if (joined.isNotEmpty) return joinedLine(joined);
    if (!e.lastPullOk) return offlineLine;
    if (_shownBase != null && _shownBase != _baseDate(p)) {
      unawaited(e.opened(source: 'pull'));
      setState(() => _day = 0);
      return newDayLine;
    }
    if (changed || active != null) setState(() => _loadedKey = null);
    if (wasOffline) {
      e.trouble.value = null;
      return backOnlineLine;
    }
    return quiet();
  }

  /// Testers who tapped "Yes, please" on the old "almost ready" card asked for this, so once the
  /// daily note exists they see "Your daily note is ready" once, on their next open.
  void _maybeNoteReady() {
    final p = ProfileScope.read(context);
    final store = LocalStore.instance;
    if (!Push.on || p.notificationsAccepted != true || store.noteOn || store.noteReadyShown) return;
    if (_day != 0 || p.activePerson != null || _showNotifyAsk) return;
    store.noteReadyShown = true;
    setState(() {
      _readyCard = true;
      _showNotifyAsk = true;
    });
  }

  /// The answer on the note card. `hour` "When my good hour starts" and `time` "At a time I pick"
  /// (1.0.5), `yes` "Turn it on" on the old ready card, `later` "Not now". A yes is followed straight
  /// away by the phone's own prompt, never cold.
  Future<void> _answerNote(String choice) async {
    HapticFeedback.lightImpact();
    final p = ProfileScope.read(context);
    final ready = _readyCard;
    final yes = choice != 'later';
    p.update((p) => p.notificationsAccepted = yes);
    Analytics.log('note_prompt', {'result': choice});
    setState(() {
      _showNotifyAsk = false;
      _readyCard = false;
    });
    if (!yes) return;
    // Set before the phone registers, so the first save already carries the choice.
    if (choice == 'hour') LocalStore.instance.noteMode = 'hour';
    if (choice == 'time') LocalStore.instance.noteMode = 'time';
    final push = Push.instance;
    if (push == null) {
      // Builds without the daily note keep the honest copy.
      _snack('Thank you. We\'ll start your daily note as soon as it\'s ready.');
      return;
    }
    final ok = await push.enable();
    Analytics.log('note_prompt', {'result': ok ? 'granted' : 'denied'});
    if (!mounted) return;
    if (ok && choice == 'time') {
      await showNoteTimeSheet(context); // pick the time now; Save sends it
    } else if (ok) {
      _snack(
          LocalStore.instance.noteMode == 'hour'
              ? 'Your note comes as your good hour starts, once a day.'
              : 'Your note comes at ${noteTimeLabel(LocalStore.instance.dailyNoteMinutes)} each day.',
          action: SnackBarAction(
            label: 'Change',
            textColor: const Color(0xFFC9C0F0),
            onPressed: () => showNoteTimeSheet(context),
          ));
    } else {
      _snack(ready
          ? 'Notifications are off for Sitara on this phone. You can turn them on in Settings.'
          : 'No problem. You can turn it on in Settings any time.');
    }
  }

  void _snack(String text, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: SitaraColors.ink,
      duration: Duration(seconds: action == null ? 4 : 6),
      // Flutter keeps a snack bar with an action on screen until it is tapped
      // (persist defaults to true when there is an action). Ours always leave on their own.
      persist: false,
      action: action,
      content: Text(text, style: SitaraType.body(14, color: SitaraColors.paper)),
    ));
  }

  /// "note_tap" when this open came from tapping the daily note (counted once), else "open".
  String _openSource() {
    final fromNote = Push.instance?.openedFromNote == true;
    if (fromNote) Push.instance!.openedFromNote = false;
    return fromNote ? 'note_tap' : 'open';
  }

  /// Back to the app from another one counts as an open too (v0.9.3). A new day in the city opens
  /// on today.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      unawaited(Analytics.flush());
      LocalStore.instance.recordLeave();
    }
    if (state != AppLifecycleState.resumed || !mounted) return;
    LocalStore.instance.recordOpen(); // for the greeting (1.0.2)
    // The person may have allowed or blocked notifications in the phone's settings meanwhile.
    unawaited(Push.instance?.refresh());
    final p = ProfileScope.read(context);
    if (!Engine.servesSelf(p)) return;
    unawaited(Engine.instance!.opened(source: _openSource()));
    // Someone may have joined from your invite while you were away (1.0.3): before, this was checked
    // only when the app started, so a friend joining showed only after closing and reopening it.
    if (p.onboarded) unawaited(_friendLoop());
    setState(() {}); // the clock has moved on; build() goes to Today when the date has changed
  }

  String? _shownBase; // the city date the day tabs were built on

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    Engine.instance?.generation.removeListener(_onEngine);
    Engine.instance?.trouble.removeListener(_onTrouble);
    Engine.instance?.saveFailed.removeListener(_onSaveFailed);
    AccountGone.cleared.removeListener(_onAccountGone);
    _retry?.cancel();
    _minute?.cancel();
    InviteService.linkArrived.removeListener(_onInviteLink);
    _scroll.dispose();
    _pull.dispose();
    super.dispose();
  }

  /// D30, revised 2 Dec 2026: ask only once someone has read down to "What can you do". At most
  /// once per session, and at most twice ever (TODO: persist the count across launches).
  /// v0.6.0 (Hitesh, 2 Dec 2026): the first visit is about a good first impression, so never ask
  /// then. On a later visit, ask only once the reader is past "Now" on a day with something still
  /// ahead (not after the good hour), at most once per session and twice in total.
  ///
  /// 1.0.5 (Hitesh, 15 Dec 2026, "Make people come back to Sitara"): asked ONCE, at the end of the
  /// first reading, with the choice of when the note comes. Waiting for a second visit missed nearly
  /// everyone (0 of ~25 real users opened on a second day), and the note is what brings people back.
  /// People asked twice under the old rule are not asked again.
  void _maybeAskForNotifications() {
    final p = ProfileScope.read(context);
    final store = LocalStore.instance;
    // noteOn: the note may have been turned on from Settings, not from this card (1.0.0).
    if (store.noteOn || store.noteOfferShown || store.notifyAsks >= 2 || _day != 0 || _showNotifyAsk ||
        p.activePerson != null || p.notificationsAccepted == true || p.notifyAskedThisSession) {
      return;
    }
    final box = _remedyKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return;
    final top = box.localToGlobal(Offset.zero).dy;
    if (top < MediaQuery.sizeOf(context).height * 0.75) {
      p.update((p) => p.notifyAskedThisSession = true);
      store.notifyAsks = store.notifyAsks + 1;
      store.noteOfferShown = true;
      setState(() => _showNotifyAsk = true);
    }
  }

  Future<(Reading, DailyContext, NatalChart)> _load(ProfileController p) async {
    final person = p.activePerson;
    final persona = person?.personaId ?? p.personaId ?? MockRepository.personasWithTime.first;
    final date = _dateAt(p, _day) ?? _baseDate(p);
    // A day without the birth chart cannot open either (build 20).
    if (Engine.servesSelf(p) &&
        person == null &&
        (!Engine.instance!.readings.containsKey(date) || Engine.instance!.natal == null)) {
      _loading = true;
      final waited = Stopwatch()..start();
      try {
        if (_day > 0) {
          await Engine.instance!.ensureTomorrow();
        } else if (_day < 0) {
          await Engine.instance!.ensureYesterday(date); // asks the server, and waits on day one (build 24)
        } else {
          await Engine.instance!.ensureToday(p);
        }
      } finally {
        _loading = false;
      }
      // How long this open waited, for the server's log (sent with the next refresh).
      if (_day >= 0) LocalStore.instance.lastWaitMs = waited.elapsedMilliseconds;
      if (_day < 0 && !Engine.instance!.readings.containsKey(date)) throw const _NoYesterday();
    }
    // Someone added by hand: their real day from the engine, worked out on request and never stored
    // (v0.9.4). Before, it was one of the preview people, which showed another city and made-up hours.
    if (person != null && Engine.servesSelf(p)) {
      final days = await PersonDays.of(person, fallbackCity: p.currentPlace, profile: p);
      final city = person.currentPlace ?? p.currentPlace;
      final r = days?.reading(_day);
      final d = city == null ? null : days?.daily(_day, city);
      if (days == null || r == null || d == null) throw StateError('person day not available');
      Analytics.log('person_view', {'day': _day < 0 ? 'yesterday' : (_day > 0 ? 'tomorrow' : 'today')});
      return (r.personalised(person.name), d, days.natal);
    }
    final results = await Future.wait([
      p.repo.reading(persona, date, thirdPerson: person != null),
      p.repo.dailyContext(persona, date),
      p.repo.natalChart(persona),
    ]);
    return (
      (results[0] as Reading).personalised(person?.name ?? p.name),
      results[1] as DailyContext,
      results[2] as NatalChart,
    );
  }

  /// Logs each section of the reading the first time it scrolls into view, once per day and tab.
  void _logDepth() {
    if (!mounted) return;
    final p = ProfileScope.read(context);
    if (p.activePerson != null) return;
    final day = _day < 0 ? 'yesterday' : (_day > 0 ? 'tomorrow' : 'today');
    final h = MediaQuery.sizeOf(context).height;
    for (final e in _sections.entries) {
      final box = e.value.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.attached) continue;
      if (box.localToGlobal(Offset.zero).dy < h * 0.9) {
        Analytics.once('depth|$day|${e.key}', 'read_depth', {'section': e.key, 'day': day});
      }
    }
  }

  void _openFakeDoor(String id, String title) => showFakeDoorSheet(context, id: id, title: title);

  Future<void> _editDetails() => editDetailsFor(context, ProfileScope.read(context).activePerson);

  @override
  Widget build(BuildContext context) {
    final p = ProfileScope.of(context);
    final person = p.activePerson;
    final base = _baseDate(p);
    final newDay = _shownBase != null && _shownBase != base;
    if (newDay && Engine.servesSelf(p)) {
      _day = 0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.hasClients) _scroll.jumpTo(0); // a new reading starts at the top
      });
    }
    _shownBase = base;
    final key = '${person?.personaId ?? p.personaId}|$_shownBase|$_day|${person?.name ?? p.name}|${person == null ? '' : jsonEncode(person.toJson())}';
    if (_viewKey != key) {
      _whole = _viewKey == null ? !widget.firstReading : newDay;
      _viewKey = key;
      _arrival = ++_arrivals;
    }
    if (_loadedKey != key) {
      _loadedKey = key;
      final load = _load(p);
      _data = load;
      load.then<void>((_) => _settledKey = key, onError: (_) => _settledKey = key);
    }
    final less = lessMotion(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: SitaraColors.paper,
      ),
      child: Scaffold(
        body: FutureBuilder<(Reading, DailyContext, NatalChart)>(
          future: _data,
          builder: (context, snap) {
            // A day still being written: the writing view, never the previous day kept on screen
            // under the new tab's name (FutureBuilder keeps the old data while it waits).
            // Yesterday too since build 24: on day one it can still be on its way from the server.
            final writing = snap.connectionState != ConnectionState.done && Engine.servesSelf(p) &&
                person == null && !Engine.instance!.readings.containsKey(_dateAt(p, _day));
            // Someone else's day still on its way: never leave the old reading up meanwhile (1.0.0).
            // A quiet reload of what is already on screen stays quiet.
            if (snap.connectionState != ConnectionState.done && person != null && Engine.servesSelf(p) &&
                _settledKey != key && !PersonDays.has(person, fallbackCity: p.currentPlace)) {
              return WritingTheirDay(key: ValueKey(key), onBack: () => p.update((p) => p.activePersonId = null));
            }
            // Something to show: the launch mark can go. While a day is being written it stays for at
            // most 2 seconds, then "Writing your day" takes over.
            final covered = LaunchMark.covering;
            // Greeting first (1.0.2): your own Today being written shows the greeting at once, in the
            // spot it keeps when the reading lands, so the launch mark can go straight away.
            final ownToday = _day == 0 && person == null && Engine.servesSelf(p);
            if ((!writing && (snap.hasData || snap.hasError)) || (writing && ownToday)) {
              WidgetsBinding.instance.addPostFrameCallback((_) => LaunchMark.ready());
            }
            if (writing) {
              if (ownToday) _wroteKey = key;
              return _WritingDay(
                date: _dateAt(p, _day)!,
                tomorrow: _day > 0,
                yesterday: _day < 0,
                onToday: _day == 0 ? null : () => setState(() => _day = 0),
                header: ownToday ? _writingHeader(p) : null,
              );
            }
            if (snap.error is _NoYesterday) {
              return _NoYesterdayView(onDay: _setDay, hasDay: (d) => _dateAt(p, d) != null);
            }
            if (snap.hasError) {
              debugPrint('Sitara home: ${snap.error}');
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(
                        Engine.servesSelf(p) && person == null && Engine.instance!.trouble.value == 'offline'
                            // No connection and nothing on the phone yet; it loads by itself once back.
                            ? 'No connection right now. Your reading will be here as soon as you are back online.'
                            : 'We could not open ${_day > 0 ? 'tomorrow' : _day < 0 ? 'yesterday' : 'today'}\'s reading. Please try again in a moment.',
                        textAlign: TextAlign.center, style: SitaraType.body(16)),
                    if (Engine.servesSelf(p)) ...[
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: () => setState(() => _loadedKey = null),
                        style: TextButton.styleFrom(foregroundColor: SitaraColors.ink),
                        child: Text('Try again', style: SitaraType.body(15, color: SitaraColors.ink, weight: FontWeight.w600)),
                      ),
                      if (_day != 0) QuietButton(label: 'Back to today', onPressed: () => setState(() => _day = 0)),
                      if (person != null)
                        QuietButton(label: 'Back to your day', onPressed: () => p.update((p) => p.activePersonId = null)),
                    ],
                  ]),
                ),
              );
            }
            if (!snap.hasData) {
              if (!Engine.servesSelf(p) || person != null) return const Center(child: ConvergingDots());
              // The server writes a new day in 5 to 15 seconds. Its facts (the good hour, how each
              // part feels) arrive first and show at once, so the wait is never blank (v0.9.3).
              if (ownToday) _wroteKey = key;
              return _WritingDay(
                date: _dateAt(p, _day)!,
                tomorrow: _day > 0,
                onToday: _day == 0 ? null : () => setState(() => _day = 0),
                header: ownToday ? _writingHeader(p) : null,
              );
            }
            final (reading, daily, natal) = snap.data!;
            // The greeting was already on screen in the writing view: it stays put, and the rest of
            // the reading follows it (greeting first, 1.0.2).
            final fromWriting = _wroteKey == key && _day == 0 && person == null;
            if (fromWriting && _landedKey != key) {
              _landedKey = key;
              _arrival = ++_arrivals; // the reading lands under a greeting already on screen
            }
            return Stack(
              children: [
                // No drifting dots on reading screens (D60, home declutter 4 Dec 2026).
                // Swipe sideways, or tap the words at the top, to move between yesterday, today and
                // tomorrow. The new day fades in; the old one stays until it is ready.
                GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onHorizontalDragEnd: (d) {
                    final v = d.primaryVelocity ?? 0;
                    if (v < -250) _setDay(_day + 1);
                    if (v > 250) _setDay(_day - 1);
                  },
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(daily.date),
                    // Under the launch mark the reading is already in place: the mark's fade is the one fade.
                    tween: Tween(begin: covered || fromWriting ? 1 : 0, end: 1),
                    duration: less ? SitaraMotion.reduced : (_whole ? SitaraMotion.arrive : SitaraMotion.calm),
                    curve: Curves.easeOutCubic,
                    builder: (_, t, child) => Opacity(opacity: t, child: child),
                    child: _ReadingView(
                  whole: _whole,
                  // Your own Today on a fresh open or a new day, with motion on.
                  greetingFirst: (_whole || fromWriting) && !less && _day == 0 && person == null,
                  arrival: _arrival,
                  day: _day,
                  onDay: _setDay,
                  hasDay: (d) => _dateAt(p, d) != null,
                  scroll: _scroll,
                  remedyKey: _remedyKey,
                  sections: _sections,
                  reading: reading,
                  daily: daily,
                  natal: natal,
                  profile: p,
                  onFakeDoor: _openFakeDoor,
                  onEdit: _editDetails,
                  onState: (_) {}, // the note card no longer waits on the hour (1.0.5)
                  pull: _pull,
                  onPull: _onPull,
                    ),
                  ),
                ),
                _NotifyAsk(
                  visible: _showNotifyAsk,
                  ready: _readyCard,
                  real: Push.on,
                  onAnswer: _answerNote,
                ),
                // An app older than the server serves (error plan, 6 Dec 2026). The reading stays readable.
                ValueListenableBuilder<bool>(
                  valueListenable: VersionGate.blocked,
                  builder: (context, blocked, _) => blocked ? const _UpdateCard() : const SizedBox.shrink(),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Minutes past midnight in the reading's city, now. Read from the city's UTC offset, so a
/// traveller's phone clock does not matter.
int cityMinutesNow(String isoInCity, {int? debugOverride}) {
  if (debugOverride != null) return debugOverride;
  final m = RegExp(r'([+-])(\d{2}):(\d{2})$').firstMatch(isoInCity);
  var offset = Duration.zero;
  if (m != null) {
    final mins = int.parse(m.group(2)!) * 60 + int.parse(m.group(3)!);
    offset = Duration(minutes: m.group(1) == '-' ? -mins : mins);
  }
  final now = DateTime.now().toUtc().add(offset);
  return now.hour * 60 + now.minute;
}

bool _isPast(String iso, int nowMinutes) {
  final c = LocalClock.fromIso(iso);
  return c.hour * 60 + c.minute <= nowMinutes;
}

HourState hourStateFor(Reading r, int nowMinutes) {
  final best = r.best;
  if (best == null) return HourState.before;
  final a = LocalClock.fromIso(best.window.start);
  final b = LocalClock.fromIso(best.window.end);
  final start = a.hour * 60 + a.minute;
  var end = b.hour * 60 + b.minute;
  if (end <= start) end += 24 * 60;
  if (nowMinutes < start) return HourState.before;
  if (nowMinutes < end) return HourState.during;
  return HourState.after;
}

class _ReadingView extends StatelessWidget {
  const _ReadingView({
    required this.whole,
    this.greetingFirst = false,
    this.arrival = 0,
    required this.day,
    required this.onDay,
    required this.hasDay,
    required this.scroll,
    required this.remedyKey,
    required this.sections,
    required this.reading,
    required this.daily,
    required this.natal,
    required this.profile,
    required this.onFakeDoor,
    required this.onEdit,
    required this.onState,
    required this.pull,
    required this.onPull,
  });

  final PullState pull;
  final Future<String?> Function(RefreshSpot spot, String name) onPull;

  final bool whole; // arrives as one piece, no line by line entrance
  final bool greetingFirst; // the greeting lands before the rest (1.0.2)
  final int arrival; // which arrival, so the greeting-first fade plays once
  final int day; // -1 yesterday, 0 today, 1 tomorrow
  final ValueChanged<int> onDay;
  final bool Function(int) hasDay;
  final ValueChanged<HourState> onState;
  final ScrollController scroll;
  final GlobalKey remedyKey;
  final Map<String, GlobalKey> sections;
  final Reading reading;
  final DailyContext daily;
  final NatalChart natal;
  final ProfileController profile;
  final void Function(String id, String title) onFakeDoor;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final person = p.activePerson;
    final dob = person?.dob ?? p.dob;
    final sunSign = dob != null ? tropicalSunSign(dob) : natal.sunSignTropical;
    final moonSign = (person == null ? p.moonSign : null) ?? natal.moonSign ?? '';
    final timeKnown = person?.timeKnown() ?? p.timeKnown;
    final basedOn = dob == null
        ? 'your birth details'
        : describeBirth(dob, person?.birthTime ?? p.birthTime, timeKnown, person?.birthPlace ?? p.birthPlace);

    // Three states by the city's clock: before the good hour, inside it, after it.
    // Tomorrow reads as if the day has not started; yesterday as if it is over.
    final todayMin = daily.sunrise == null ? 9 * 60 : cityMinutesNow(daily.sunrise!, debugOverride: p.debugMinutes);
    // Yesterday is over: 48h puts every part, Night past midnight included, behind "now" (v0.9.4;
    // 24h left the Night part marked NOW).
    final nowMin = day > 0 ? 0 : (day < 0 ? 48 * 60 : todayMin);
    final state = day > 0
        ? HourState.before
        : day < 0
            ? HourState.after
            : (daily.sunrise == null ? HourState.before : hourStateFor(reading, nowMin));
    if (day == 0) onState(state);
    final key = state.name; // before | during | after
    // After the hour but before 5pm, speak to the rest of the afternoon rather than the evening.
    final textKey = state == HourState.after && nowMin < 17 * 60 ? 'after_day' : key;
    final v5 = reading.v5;
    final name = person?.name ?? p.name;
    // By the city's clock on every tab. No sunrise (far north) still has a clock.
    final clock = daily.sunrise != null ? todayMin : (Engine.servesSelf(p) ? Engine.instance!.cityMinutes() : null);
    final today = DateTime.parse(daily.date).subtract(Duration(days: day));
    // Your own Today notices the moment (1.0.2, HANDBOOK 8.3); other tabs and other people's days
    // keep the plain hello, which greets you now rather than the day you are looking at.
    final Greeting? greeting = clock == null
        ? null
        : (person == null && day == 0)
            ? greetingNow(
                name: name,
                dob: p.dob,
                minutes: clock,
                today: today,
                readingKnown: true,
                inGoodHour: state == HourState.during,
                slowerDay: reading.tone == 'careful' || reading.tone == 'rough',
                beforeGoodHour: state == HourState.before,
              )
            : plainHello(name.trim().isEmpty ? '' : name.trim().split(RegExp(r'\s+')).first, clock, today);
    final headline = day < 0
        // Someone else's yesterday is a read, not a question to you (Hitesh, 5 Dec 2026).
        ? (person == null ? 'How did yesterday feel to you?' : 'How yesterday read for $name.')
        : v5?.headlines[textKey] ?? v5?.headlines[key] ?? reading.headline;
    final under = day < 0
        ? (v5?.themePast ?? ourReadOfYesterday(v5?.theme ?? ''))
        : dayWords(v5?.unders[textKey] ?? v5?.unders[key] ?? reading.summary, day);
    // "What moved today" and the hours block turn to the evening and tomorrow at 5pm in the city,
    // like the headline, not the minute the good hour ends (decided 6 Dec 2026): a morning good hour
    // used to hide a Leave empty window still ahead.
    final evening = state == HourState.after && nowMin >= 17 * 60;
    final areas = v5 == null ? const <MovedArea>[] : (evening ? v5.areasEvening : v5.areasNow);
    final remedy = reading.remedies.isEmpty ? null : reading.remedies.first;
    // One small thing (D101): a daylight-only item swaps for its after-dark one at sunset.
    final until = reading.smallThing?.until;
    final small = until != null && day == 0 && minutesOnDay(until, daily.date) <= nowMin
        ? (reading.smallThingAfterDark ?? reading.smallThing)
        : reading.smallThing;
    final sr = daily.sunrise == null ? 6 * 60 : LocalClock.fromIso(daily.sunrise!).hour * 60 + LocalClock.fromIso(daily.sunrise!).minute;

    final firstName = name.trim().isEmpty ? '' : name.trim().split(RegExp(r'\s+')).first;
    final spot = spotFor(
      day: day,
      someoneElse: person != null,
      minutes: clock ?? 12 * 60,
      slowerDay: reading.tone == 'careful' || reading.tone == 'rough',
    );
    return PullToRefresh(
      state: pull,
      onRefresh: () => onPull(spot, firstName),
      child: CustomScrollView(
      controller: scroll,
      // Never past the top: there the rubber band takes over (1.0.4, widgets/pull_refresh.dart).
      physics: const TopBandPhysics(parent: AlwaysScrollableScrollPhysics()),
      slivers: [
        SliverSafeArea(
          bottom: false,
          sliver: SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            // Greeting first (1.0.2): on a fresh open or a new day the arc and the greeting land
            // first; the rest of the reading follows 300ms after the launch mark has gone.
            sliver: SliverMainAxisGroup(slivers: [
            SliverList.list(
              children: [
                _TopBar(daily: daily, day: day, onDay: onDay, hasDay: hasDay),
                if (kDebugMode && !Engine.servesSelf(p)) _DebugBar(profile: p),
                const SizedBox(height: 18),
                // The day as a thin arc with the Bindu dot at "now" (motion theme, 2 Dec 2026).
                // Tap it for the day's hours.
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: day != 0 ? null : () {
                    HapticFeedback.selectionClick();
                    LocalStore.instance.arcHintSeen = true;
                    showDayArcSheet(context,
                        daily: daily, reading: reading, nowMinutes: nowMin, state: state, tomorrow: v5?.tomorrow);
                  },
                  child: Column(children: [
                    DayArc(pull: pull, fraction: () {
                      if (day != 0) return day < 0 ? 1.0 : 0.0;
                      final n = daily.sunrise == null ? nowMin : cityMinutesNow(daily.sunrise!, debugOverride: p.debugMinutes);
                      return (n - sr) / (22 * 60 - sr);
                    }),
                  ]),
                ),
              ],
            ),
            // Everything below the day line rides down with the dot while the line is stretched (1.0.4).
            PullFollow(state: pull, sliver: SliverMainAxisGroup(slivers: [
            SliverList.list(
              children: [
                const SizedBox(height: 26),
                // A quiet greeting with the name (1.0.0). Tap to see someone else's day.
                FadeRise(
                  still: whole,
                  child: PullLine(state: pull, otherwise: Row(children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: GestureDetector(
                          onTap: () => showDayForSheet(context),
                          behavior: HitTestBehavior.opaque,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: person == null && greeting != null
                                    ? GreetingText(greeting)
                                    : Text(person != null ? '$name\'s day' : (name.isEmpty ? 'Your day' : name),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: SitaraType.body(15, color: SitaraColors.muted)),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.expand_more_rounded, size: 18, color: SitaraColors.muted),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // The share menu (6 Dec 2026): send a good wish, find your hour with someone, or
                    // share today's card. Your own day only.
                    if (person == null && day == 0)
                      IconButton(
                        tooltip: 'Share',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => showShareMenu(context, headline: headline, block: reading.wish, date: daily.date),
                        icon: const Icon(Icons.ios_share_rounded, size: 20, color: SitaraColors.muted),
                      ),
                  ])),
                ),
              ],
            ),
            _AfterGreeting(
              enabled: greetingFirst,
              arrival: arrival,
              sliver: SliverList.list(
              children: [
                const SizedBox(height: 10),
                // The date sits above the headline on all three days; the switcher says which day.
                // The city's name shows only when the phone is in another zone ("London time").
                Text(
                    [
                      formatContractDate(daily.date).toUpperCase(),
                      if (daily.sunrise != null && !sameOffsetAsPhone(daily.sunrise!))
                        '${cityLabel(p, daily).toUpperCase()} TIME',
                    ].join('  ·  '),
                    style: SitaraType.label(11, color: SitaraColors.dusk)),
                // Offline with the day already on the phone (error plan, 6 Dec 2026): show it, and say so.
                if (person == null && Engine.servesSelf(p) && Engine.instance!.trouble.value == 'offline') ...[
                  const SizedBox(height: 4),
                  Text('Offline. Showing what you saw earlier.', style: SitaraType.body(13, color: SitaraColors.muted)),
                ],
                const SizedBox(height: 10),
                FadeRise(
                  still: whole,
                  delay: const Duration(milliseconds: 250),
                  child: Text.rich(TextSpan(children: timeSpans(headline, SitaraType.display(31)))),
                ),
                if (under.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  FadeRise(
                    still: whole,
                    delay: const Duration(milliseconds: 600),
                    child: Text.rich(
                        TextSpan(children: timeSpans(under, SitaraType.body(16, color: SitaraColors.inkSoft)))),
                  ),
                ],
                // Someone added without a birth time: say plainly the read is rougher, and how to sharpen it.
                if (person != null && !timeKnown && !person.joined) ...[
                  const SizedBox(height: 18),
                  _BirthTimeNudge(name: name, onAdd: onEdit, onAsk: () => showInviteComposer(context, person: person)),
                ],
                // Joined from your invite: their birth time stays with them (6 Dec 2026), so instead of
                // a rough window worked out without it, the hour you share shows below (1.0.3).
                if (day < 0 && person == null) ...[
                  const SizedBox(height: 22),
                  _YesterdayCheck(date: daily.date, tone: reading.tone, onToday: () => onDay(0)),
                ],
                const SizedBox(height: 34),
                if (day < 0)
                  const SizedBox.shrink()
                else if (person != null && person.joined && !timeKnown && Engine.servesSelf(p))
                  HourTogetherBlock(key: ValueKey('together-${person.id}-$day'), profile: p, person: person, day: day)
                else if (daily.hasWindows)
                  FadeRise(
                    still: whole,
                    key: sections['hours'],
                    delay: const Duration(milliseconds: 900),
                    child: HoursBlockV5(
                      state: day == 0 && state == HourState.after && nowMin < 17 * 60 ? 'after_day' : key,
                      best: reading.best,
                      avoid: reading.avoid,
                      nowMinutes: nowMin,
                      date: daily.date,
                      whose: person == null ? 'Your' : "${person.name}'s",
                      timeKnown: timeKnown,
                      onTomorrow: hasDay(1) ? () => onDay(1) : null,
                    ),
                  )
                else
                  Text('No clear sunrise in ${cityLabel(p, daily)} today, so no hours to pick. Go by how you feel.',
                      style: SitaraType.body(15, color: SitaraColors.muted)),
                if (v5 != null && v5.parts.isNotEmpty) ...[
                  SizedBox(key: sections['parts'], height: 44),
                  DayPartsV5(parts: v5.parts, nowMinutes: nowMin, date: daily.date, summary: v5.partsSummary),
                ],
                if (day >= 0 && areas.isNotEmpty) ...[
                  SizedBox(key: sections['areas'], height: 40),
                  MovedAreasV5(areas: areas, personName: person?.name),
                ],
                const SizedBox(height: 30),
                Divider(key: remedyKey, height: 1, color: SitaraColors.paperDeep),
                if (day >= 0 && person == null && (small != null || remedy != null)) ...[
                  SizedBox(key: sections['small'], height: 22),
                  if (small != null) SmallThingV5(thing: small, day: day) else OneRemedyV5(remedy: remedy!),
                  const SizedBox(height: 12),
                ],
                if (day >= 0) ExpandSection(
                  key: sections['why'],
                  title: 'Why this reading?',
                  onOpen: () => Analytics.log('why_open', {'day': day > 0 ? 'tomorrow' : 'today'}),
                  child: WhyTaggedV5(
                    why: v5?.why ?? const [],
                    sunSign: sunSign,
                    moonSign: moonSign,
                    basedOn: basedOn,
                    onEdit: onEdit,
                    timeKnown: timeKnown,
                  ),
                ),
                // Ask Sitara after the whole reading, so your day reads in one go (agreed 6 Dec 2026).
                if (person == null && day >= 0) ...[
                  SizedBox(key: sections['ask'], height: 32),
                  AskSitaraTile(questions: askExamples(p.people.map((f) => f.name).toList())),
                ],
                if (person != null && day == 0) ...[
                  const SizedBox(height: 24),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: QuietButton(
                      label: 'Send $name a good wish',
                      color: SitaraColors.dusk,
                      onPressed: () => showWishComposer(context, to: person, from: 'person', block: Engine.servesSelf(p) ? _ownWish(p) : null),
                    ),
                  ),
                ],
                if (person != null) _GetSitara(key: ValueKey(person.id), person: person, profile: p),
                const SizedBox(height: 40),
                // Someone else's day leads back to yours, or on to another person (Hitesh, 5 Dec 2026).
                if (person != null) ...[
                  FakeDoorTile(
                    id: 'back_to_me',
                    title: 'Back to your day',
                    subtitle: 'Your own reading, from your own chart.',
                    onTap: (id, title) {
                      if (scroll.hasClients) scroll.jumpTo(0);
                      p.update((p) {
                        p.activePersonId = null;
                        p.getSitaraVisibleNow = null;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  FakeDoorTile(
                    id: 'see_other',
                    title: 'See someone else\'s day',
                    subtitle: 'Someone you added, or add someone new.',
                    onTap: (id, title) => showDayForSheet(context),
                  ),
                ] else ...[
                // The people space (6 Dec 2026): on Today it shows your people and shared hours, the
                // good wish card on its day, or this tile when nobody is added. Other days keep the tile.
                if (day == 0)
                  PeopleSpace(
                    key: sections['people'],
                    profile: p,
                    reading: reading,
                    date: daily.date,
                    nowMin: nowMin,
                    cityName: cityLabel(p, daily),
                  )
                else
                  FakeDoorTile(
                    id: 'pair_entry',
                    title: 'See your day with someone you love',
                    subtitle: 'Add a partner, family or a friend and see the hours you share.',
                    onTap: (id, title) => showDayForSheet(context),
                  ),
                const SizedBox(height: 32),
                const SectionLabel('Coming soon'),
                const SizedBox(height: 12),
                FakeDoorTile(
                  id: 'muhurat',
                  title: 'Planning something big?',
                  subtitle: 'Find the best day for it.',
                  onTap: onFakeDoor,
                ),
                ],
                SizedBox(key: sections['end'], height: 56),
                Center(
                  child: Opacity(
                    opacity: 0.45,
                    child: Image.asset('assets/brand/wordmark.png', height: 22, semanticLabel: 'Sitara'),
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
            ),
            ])),
            ]),
          ),
        ),
      ],
    ),
    );
  }
}

/// At the bottom of someone else's reading, once per person: they can have it on their own phone.
class _GetSitara extends StatefulWidget {
  const _GetSitara({super.key, required this.person, required this.profile});
  final Person person;
  final ProfileController profile;

  @override
  State<_GetSitara> createState() => _GetSitaraState();
}

class _GetSitaraState extends State<_GetSitara> {
  // Shown once per added person. It counts as seen only when it is actually on screen, and it
  // stays for the rest of that visit (Flutter builds list rows a little before they scroll in).
  late final bool _show = !widget.profile.getSitaraShown.contains(widget.person.id) ||
      widget.profile.getSitaraVisibleNow == widget.person.id;
  ScrollPosition? _position;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _position?.removeListener(_check);
    _position = Scrollable.maybeOf(context)?.position;
    _position?.addListener(_check);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  void _check() {
    if (!_show || !mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return;
    final top = box.localToGlobal(Offset.zero).dy;
    if (top < MediaQuery.sizeOf(context).height) {
      widget.profile.getSitaraShown.add(widget.person.id);
      widget.profile.getSitaraVisibleNow = widget.person.id;
      _position?.removeListener(_check);
      _position = null;
    }
  }

  @override
  void dispose() {
    _position?.removeListener(_check);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_show) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('If this is your day, ${widget.person.name}, you can have it on your own phone.',
              style: SitaraType.body(15)),
          QuietButton(
            label: 'Get Sitara',
            color: SitaraColors.dusk,
            onPressed: () => launchUrl(Uri.parse('https://sitara.today/?utm_source=app&utm_medium=share'),
                mode: LaunchMode.externalApplication),
          ),
        ],
      ),
    );
  }
}

/// The city the reader picked ("Pune time"), not the mock's city. The mock's times are in its own
/// zone, so the picked name is used only when the zone matches; otherwise the mock city stays.
String cityLabel(ProfileController p, DailyContext daily) {
  final place = p.activePerson?.currentPlace ?? (p.activePerson == null ? p.currentPlace : null);
  if (place == null || place.tz != daily.city.tz) return daily.city.name;
  return place.name.split(', ').first;
}

class _TopBar extends StatelessWidget {
  const _TopBar({this.daily, required this.day, required this.onDay, required this.hasDay});
  final DailyContext? daily;
  final int day;
  final ValueChanged<int> onDay;
  final bool Function(int) hasDay;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Expanded(child: DaySwitch(day: day, onDay: onDay, hasDay: hasDay)),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Settings',
            onPressed: () {
              HapticFeedback.selectionClick();
              showSettingsSheet(context);
            },
            icon: const Icon(Icons.tune_rounded, size: 20, color: SitaraColors.muted),
          ),
        ],
      ),
    );
  }
}

/// Yesterday, Today, Tomorrow as one filled pill (home declutter, approved 4 Dec 2026). The chosen
/// day sits on a raised paper chip that glides between the three. On the first three opens a soft
/// light passes once over "Tomorrow", so people find it without being told.
class DaySwitch extends StatefulWidget {
  const DaySwitch({super.key, required this.day, required this.onDay, required this.hasDay});
  final int day;
  final ValueChanged<int> onDay;
  final bool Function(int) hasDay;

  @override
  State<DaySwitch> createState() => _DaySwitchState();
}

class _DaySwitchState extends State<DaySwitch> with SingleTickerProviderStateMixin {
  static bool _shimmeredThisOpen = false;
  late final AnimationController _shine =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void initState() {
    super.initState();
    if (!_shimmeredThisOpen && LocalStore.instance.visits <= 3) {
      _shimmeredThisOpen = true;
      Future.delayed(const Duration(milliseconds: 1400), () {
        if (mounted && widget.day == 0 && !lessMotion(context)) _shine.forward();
      });
    }
  }

  @override
  void dispose() {
    _shine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = lessMotion(context);
    Widget seg(String label, int d) {
      final on = d == widget.day;
      final there = widget.hasDay(d);
      Widget text = AnimatedDefaultTextStyle(
        duration: SitaraMotion.quick,
        style: SitaraType.body(13.5,
            color: on ? SitaraColors.ink : SitaraColors.inkSoft.withValues(alpha: there ? 0.85 : 0.3),
            weight: on ? FontWeight.w600 : FontWeight.w400),
        child: Text(label, maxLines: 1),
      );
      if (d == 1) {
        text = AnimatedBuilder(
          animation: _shine,
          builder: (_, child) => _shine.value == 0 || _shine.isCompleted
              ? child!
              : ShaderMask(
                  blendMode: BlendMode.srcATop,
                  shaderCallback: (r) {
                    final x = -0.6 + 2.2 * Curves.easeInOutSine.transform(_shine.value);
                    return LinearGradient(
                      colors: const [SitaraColors.inkSoft, SitaraColors.dusk, SitaraColors.inkSoft],
                      stops: [(x - 0.25).clamp(0.0, 1.0), x.clamp(0.0, 1.0), (x + 0.25).clamp(0.0, 1.0)],
                    ).createShader(r);
                  },
                  child: child,
                ),
          child: text,
        );
      }
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          label: label,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: there && !on ? () => widget.onDay(d) : null,
            child: SizedBox(height: 34, child: Center(child: text)),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: SitaraColors.paperDeep, borderRadius: BorderRadius.circular(99)),
      child: Stack(children: [
        Positioned.fill(
          child: AnimatedAlign(
            duration: still ? Duration.zero : SitaraMotion.calm,
            curve: SitaraMotion.ease,
            alignment: Alignment(widget.day.toDouble(), 0),
            child: FractionallySizedBox(
              widthFactor: 1 / 3,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: SitaraColors.paper,
                  borderRadius: BorderRadius.circular(99),
                  boxShadow: [
                    BoxShadow(color: SitaraColors.ink.withValues(alpha: 0.10), blurRadius: 3, offset: const Offset(0, 1)),
                  ],
                ),
              ),
            ),
          ),
        ),
        Row(children: [seg('Yesterday', -1), seg('Today', 0), seg('Tomorrow', 1)]),
      ]),
    );
  }
}

/// Yesterday's check-in (reworked 4 Dec 2026): we say what we read, ask how it felt, and answer
/// warmly. Answers stay on the phone. Later they show how often Sitara gets your days right, once
/// the real engine is in (the "trust mirror", hidden until then).
class _YesterdayCheck extends StatefulWidget {
  const _YesterdayCheck({required this.date, required this.tone, required this.onToday});
  final String date;
  final String tone; // the engine's read of the day: rough | careful | split | steady | good | strong
  final VoidCallback onToday;

  @override
  State<_YesterdayCheck> createState() => _YesterdayCheckState();
}

class _YesterdayCheckState extends State<_YesterdayCheck> {
  late String? _pick = LocalStore.instance.checkIn(widget.date);

  @override
  Widget build(BuildContext context) {
    final picked = _pick != null;
    Widget chip(String id, String label) {
      final on = _pick == id;
      return Expanded(
        child: Padding(
          padding: EdgeInsets.zero,
          child: Material(
            color: on ? SitaraColors.ink : SitaraColors.paperDeep.withValues(alpha: picked ? 0.55 : 1),
            shape: const StadiumBorder(),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () {
                HapticFeedback.selectionClick();
                LocalStore.instance.setCheckIn(widget.date, id);
                setState(() => _pick = id);
              },
              child: SizedBox(
                height: 44,
                child: Center(
                  child: Text(label,
                      style: SitaraType.body(15,
                          color: on ? SitaraColors.paper : SitaraColors.ink.withValues(alpha: picked ? 0.5 : 1))),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final reply = _pick == null ? null : checkInReply(_pick!, widget.tone);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        chip('easy', 'Easy'),
        const SizedBox(width: 10),
        chip('mixed', 'Mixed'),
        const SizedBox(width: 10),
        chip('hard', 'Hard'),
      ]),
      AnimatedSize(
        duration: SitaraMotion.calm,
        curve: SitaraMotion.ease,
        alignment: Alignment.topLeft,
        child: reply == null
            ? const SizedBox(width: double.infinity)
            : Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 18),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                decoration: BoxDecoration(color: SitaraColors.paperDeep, borderRadius: BorderRadius.circular(16)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(reply, style: SitaraType.display(17)),
                  const SizedBox(height: 6),
                  Text('Today is a new one.', style: SitaraType.body(13.5, color: SitaraColors.inkSoft)),
                  TextButton(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero, foregroundColor: SitaraColors.ink),
                    onPressed: widget.onToday,
                    child: Text('See today  →',
                        style: SitaraType.body(13.5, color: SitaraColors.ink, weight: FontWeight.w600)),
                  ),
                ]),
              ),
      ),
    ]);
  }
}

/// The warm line after a check-in. Never an argument, never a guilt line. "Hard" on a day we read
/// as heavy says the sky was the cause; "Easy" on such a day is simply good news.
String checkInReply(String pick, String tone) {
  final heavy = tone == 'rough' || tone == 'careful';
  switch (pick) {
    case 'hard':
      return heavy
          ? 'Sorry it was a hard one. The heavy part was the sky, not you.'
          : 'Sorry yesterday was hard. Thank you for sharing.'; // 1.0.4: check-ins stay on the phone until phase 2
    case 'easy':
      return heavy ? 'Easier than we read it. Good.' : 'Good. That is how we read it too.';
    default:
      return tone == 'split'
          ? 'Mixed is how we read it too. Thank you for telling us.'
          : 'Thank you for telling us. Mixed days are common.';
  }
}

/// Debug-only: shows which mock persona is behind the screen and lets you step through the 7 days.
class _DebugBar extends StatelessWidget {
  const _DebugBar({required this.profile});
  final ProfileController profile;

  @override
  Widget build(BuildContext context) {
    final persona = profile.personaId ?? MockRepository.personasWithTime.first;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        runSpacing: 6,
        children: [
          GestureDetector(
            onTap: () {
              final all = [...MockRepository.personasWithTime, MockRepository.personaNoTime];
              final next = all[(all.indexOf(persona) + 1) % all.length];
              profile.update((p) {
                p.personaId = next;
                p.timeMode = next == MockRepository.personaNoTime ? BirthTimeMode.unknown : BirthTimeMode.exact;
                p.moonSign = null;
              });
            },
            child: Text('Preview data: ${MockRepository.personaLabel[persona]}  (tap to switch)',
                style: SitaraType.body(11, color: SitaraColors.dusk)),
          ),
          for (final (label, mins) in const <(String, int?)>[('Now', null), ('9am', 540), ('1:30pm', 810), ('7pm', 1140)])
            GestureDetector(
              onTap: () => profile.update((p) => p.debugMinutes = mins),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: profile.debugMinutes == mins ? SitaraColors.ink : SitaraColors.paperDeep,
                ),
                child: Text(label,
                    style: SitaraType.body(11,
                        color: profile.debugMinutes == mins ? SitaraColors.paper : SitaraColors.inkSoft)),
              ),
            ),
          for (final d in MockRepository.mockDates)
            GestureDetector(
              onTap: () => profile.update((p) => p.mockDate = d),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: d == profile.mockDate ? SitaraColors.dusk : SitaraColors.paperDeep,
                ),
                child: Text(d.substring(8),
                    style: SitaraType.body(11, color: d == profile.mockDate ? SitaraColors.paper : SitaraColors.inkSoft)),
              ),
            ),
        ],
      ),
    );
  }
}

/// D30: a soft card, not a cold OS prompt. Shown once someone has read down to "What can you do".
/// `real`: the daily note exists in this build (4 Dec 2026), so the copy promises it plainly.
/// `ready`: the one-time card for people who said yes to the old "almost ready" copy.
class _NotifyAsk extends StatelessWidget {
  const _NotifyAsk({required this.visible, required this.ready, required this.real, required this.onAnswer});
  final bool visible;
  final bool ready;
  final bool real;
  final ValueChanged<String> onAnswer;

  @override
  Widget build(BuildContext context) {
    // The 1.0.5 offer (mockup https://claude.ai/artifact/RWSYomz3h2svJLt2t9QM58, Note artboard): one
    // question, the choice of when, and Not now. The good hour comes first: it is the default.
    final offer = real && !ready;
    return AnimatedPositioned(
      duration: SitaraMotion.slow,
      curve: SitaraMotion.ease,
      left: 16,
      right: 16,
      bottom: visible ? 24 : -420, // fully off screen, sample note included
      child: SafeArea(
        top: false,
        child: Material(
          color: SitaraColors.ink,
          borderRadius: BorderRadius.circular(24),
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    ready
                        ? 'Your daily note is ready'
                        : offer
                            ? 'Want one short note about your day?'
                            : 'Want your good hour each day?',
                    style: SitaraType.display(22, color: SitaraColors.paper)),
                const SizedBox(height: 6),
                Text(
                  ready
                      ? 'You asked for this earlier. It comes at '
                          '${noteTimeLabel(LocalStore.instance.dailyNoteMinutes)} with your good hour.'
                      : real
                          ? 'One a day, never more. Choose when it comes.'
                          : 'Daily notes are almost ready. Say yes and yours will start with your good hour, '
                              'around 7am, as soon as they switch on.',
                  style: SitaraType.body(14, color: SitaraColors.paper.withValues(alpha: 0.7)),
                ),
                const SizedBox(height: 14),
                if (offer) ...[
                  SitaraButton(label: 'When my good hour starts', dark: true, onPressed: () => onAnswer('hour')),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: SitaraColors.paper,
                        side: BorderSide(color: SitaraColors.paper.withValues(alpha: 0.5)),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () => onAnswer('time'),
                      child: Text('At a time I pick',
                          style: SitaraType.body(15, color: SitaraColors.paper, weight: FontWeight.w500, height: 1)),
                    ),
                  ),
                  Center(
                    child: QuietButton(
                      label: 'Not now',
                      color: SitaraColors.paper.withValues(alpha: 0.7),
                      onPressed: () => onAnswer('later'),
                    ),
                  ),
                ] else
                Row(
                  children: [
                    Expanded(
                        child: SitaraButton(
                            label: ready ? 'Turn it on' : 'Yes, please', dark: true, onPressed: () => onAnswer('yes'))),
                    const SizedBox(width: 8),
                    QuietButton(
                      label: 'Not now',
                      color: SitaraColors.paper.withValues(alpha: 0.7),
                      onPressed: () => onAnswer('later'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


/// Tapping the day arc: where you are in the day, today's good hour (ahead or past), tomorrow's.
Future<void> showDayArcSheet(BuildContext context,
    {required DailyContext daily,
    required Reading reading,
    required int nowMinutes,
    required HourState state,
    WindowLine? tomorrow}) {
  final h = nowMinutes ~/ 60 % 24, m = nowMinutes % 60;
  final now = LocalClock(h, m).format();
  Widget row(String label, String time, String note, {bool accent = true}) => Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 110, child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(label, style: SitaraType.body(13.5, color: SitaraColors.muted)),
          )),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(time, style: SitaraType.display(22, color: accent ? SitaraColors.dusk : SitaraColors.ink)),
              if (note.isNotEmpty) Text(note, style: SitaraType.body(14)),
            ]),
          ),
        ]),
      );
  final best = reading.best;
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: SitaraColors.paper,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 0, 28, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Where you are today', style: SitaraType.display(24)),
          const SizedBox(height: 6),
          Text('The bindu, our little dot, shows where you are in the day, from sunrise to night.',
              style: SitaraType.body(14, color: SitaraColors.muted)),
          const SizedBox(height: 20),
          row('Now', now, '${cityLabel(ProfileScope.read(context), daily)} time', accent: false),
          if (best != null)
            row(
              state == HourState.after ? 'Good hour, earlier' : (state == HourState.during ? 'Good hour, now' : 'Good hour'),
              formatSpan(best.window.start, best.window.end),
              best.text,
            ),
          // Never the same line twice: if tomorrow's hour suits the same thing, say so briefly.
          if (tomorrow != null)
            row('Tomorrow', formatSpan(tomorrow.window.start, tomorrow.window.end),
                best != null && tomorrow.text == best.text ? 'Good for the same kind of thing.' : tomorrow.text),
        ]),
      ),
    ),
  );
}

/// No reading for yesterday on the phone: the account started today (the engine writes yesterday
/// on day one, and since 1.0.4 after a skipped day too, so this is mostly the offline case). Approved by Hitesh, 4 Dec 2026. Since build 24
/// the tab asks the server first and, on day one, waits for it ([Engine.ensureYesterday]), so this
/// shows only when the server cannot be reached or yesterday was never written.
class _NoYesterday implements Exception {
  const _NoYesterday();
}

class _NoYesterdayView extends StatelessWidget {
  const _NoYesterdayView({required this.onDay, required this.hasDay});
  final ValueChanged<int> onDay;
  final bool Function(int) hasDay;

  /// The account started today (consent tapped today, phone time). Missing consent time: assume yes.
  bool get firstDay {
    final c = DateTime.tryParse(LocalStore.instance.consentAt ?? '')?.toLocal();
    if (c == null) return true;
    final now = DateTime.now();
    return c.year == now.year && c.month == now.month && c.day == now.day;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragEnd: (d) {
          if ((d.primaryVelocity ?? 0) < -250) onDay(0);
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 12, 28, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.only(right: 52),
              child: DaySwitch(day: -1, onDay: onDay, hasDay: hasDay),
            ),
            const Spacer(),
            // Day one says so; a returning person (since 1.0.4 the server writes a skipped yesterday on
            // the next open) only sees this when the server could not be reached.
            Text(firstDay ? 'Your first day with Sitara is today.' : "Yesterday's reading isn't here yet.",
                style: SitaraType.display(26)),
            const SizedBox(height: 10),
            Text(firstDay ? "Yesterday's reading isn't on your phone yet." : 'Check your connection, then come back to this tab.',
                style: SitaraType.body(16, color: SitaraColors.inkSoft, height: 1.5)),
            const SizedBox(height: 8),
            TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero, foregroundColor: SitaraColors.ink),
              onPressed: () => onDay(0),
              child: Text('See today  →', style: SitaraType.body(14, color: SitaraColors.ink, weight: FontWeight.w600)),
            ),
            const Spacer(flex: 2),
          ]),
        ),
      ),
    );
  }
}


/// "Writing your day": the engine's facts while the written reading is on its way (v0.9.3).
/// Before the facts arrive (or from a server without them) it is the calm loader on its own.
class _WritingDay extends StatelessWidget {
  const _WritingDay({required this.date, required this.tomorrow, this.yesterday = false, this.onToday, this.header});
  final String date;
  final bool tomorrow;

  /// A brand-new account's yesterday, still being written by the server (build 24).
  final bool yesterday;
  final VoidCallback? onToday;

  /// Your own Today (greeting first, 1.0.2): the greeting sits at the top from the first frame, and
  /// "Putting your day in words" joins it after a second, so a fast server never flashes it.
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: Engine.instance!.generation,
      builder: (context, _, __) {
        final f = Engine.instance!.facts[date];
        final hour = (f?['good_hour'] as Map?)?.cast<String, dynamic>();
        // Some days have no good hour, and late in the day today's is over: then the line stays "Just a moment."
        final hourAhead = hour != null && DateTime.parse(hour['end'] as String).isAfter(DateTime.now());
        final parts = ((f?['parts'] as List?) ?? const []).cast<Map>();
        final summary = f?['parts_summary'] as String?;
        final body = Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const ConvergingDots(),
                const SizedBox(height: 28),
                _WritingTitle(tomorrow
                    ? 'Putting tomorrow in words'
                    : (yesterday ? 'Putting yesterday in words' : 'Putting your day in words')),
                const SizedBox(height: 8),
                Text(hourAhead ? 'Your good hour is already here.' : 'Just a moment.',
                    textAlign: TextAlign.center, style: SitaraType.body(15, color: SitaraColors.inkSoft)),
                // After 10 seconds (error plan, 6 Dec 2026). The server sends the template version
                // at 10 seconds after the facts, so this rarely shows for long.
                _SlowLine(key: ValueKey(date)),
                // Makes room first, then the facts fade in. Nothing is clipped on the way: the last row
                // used to open with the "g" of "Evening" cut off (build 20).
                AnimatedSize(
                  duration: lessMotion(context) ? const Duration(milliseconds: 1) : SitaraMotion.calm,
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  clipBehavior: Clip.none,
                  child: f == null
                      ? const SizedBox(width: double.infinity)
                      : Padding(
                          padding: const EdgeInsets.only(top: 36),
                          child: FadeRise(
                              delay: SitaraMotion.quick,
                              child: Column(children: [
                            if (hour != null) ...[
                              Text('GOOD HOUR', style: SitaraType.label(11)),
                              const SizedBox(height: 6),
                              Text(formatSpan(hour['start'] as String, hour['end'] as String),
                                  style: SitaraType.display(26)),
                              if (hour['text'] is String) ...[
                                const SizedBox(height: 6),
                                Text(hour['text'] as String,
                                    textAlign: TextAlign.center, style: SitaraType.body(15, color: SitaraColors.inkSoft)),
                              ],
                              const SizedBox(height: 28),
                            ],
                            if (summary != null)
                              Text(summary, textAlign: TextAlign.center, style: SitaraType.body(15, color: SitaraColors.inkSoft))
                            else
                              for (final part in parts)
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 5),
                                  child: Row(children: [
                                    Expanded(
                                      child: Text('${part['name']}',
                                          style: SitaraType.body(15, color: SitaraColors.ink, weight: FontWeight.w500)),
                                    ),
                                    Text('${part['feel']}', style: SitaraType.body(15, color: SitaraColors.inkSoft)),
                                  ]),
                                ),
                          ])),
                        ),
                ),
                if (onToday != null) ...[
                  const SizedBox(height: 24),
                  QuietButton(label: 'Back to today', onPressed: onToday!),
                ],
              ]),
            ),
          );
        if (header == null) return SafeArea(child: body);
        return SafeArea(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(padding: const EdgeInsets.symmetric(horizontal: 28), child: header!),
            Expanded(
              child: lessMotion(context)
                  ? body
                  : FadeRise(delay: const Duration(seconds: 1), duration: SitaraMotion.calm, child: body),
            ),
          ]),
        );
      },
    );
  }
}


/// The writing view's title, on one line: narrow phones shrink it a little instead of wrapping.
class _WritingTitle extends StatelessWidget {
  const _WritingTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) =>
      FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1, style: SitaraType.display(24)));
}

/// Someone else's day on its way from the server (1.0.0), in place of whatever was on screen before.
class WritingTheirDay extends StatelessWidget {
  const WritingTheirDay({super.key, required this.onBack});
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const ConvergingDots(),
              const SizedBox(height: 28),
              const _WritingTitle('Putting their day in words'),
              const SizedBox(height: 8),
              Text('Just a moment.',
                  textAlign: TextAlign.center, style: SitaraType.body(15, color: SitaraColors.inkSoft)),
              const _SlowLine(),
              const SizedBox(height: 24),
              QuietButton(label: 'Back to your day', onPressed: onBack),
            ]),
          ),
        ),
      );
}

/// Someone added without a birth time: their reading is rougher, and their birth time sharpens it.
class _BirthTimeNudge extends StatelessWidget {
  const _BirthTimeNudge({required this.name, required this.onAdd, required this.onAsk});
  final String name;
  final VoidCallback onAdd;
  final VoidCallback onAsk; // story 1 invite: "I added your birth date... could you add your birth time?"


  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 10, 10),
      decoration: BoxDecoration(
        color: SitaraColors.paperDeep.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Without $name\'s birth time, this is a rougher read. Ask $name for it, and the hours get sharper.',
            style: SitaraType.body(14.5, color: SitaraColors.inkSoft)),
        Wrap(children: [
          QuietButton(label: 'Ask $name', color: SitaraColors.dusk, onPressed: onAsk),
          QuietButton(label: 'Add the birth time', color: SitaraColors.dusk, onPressed: onAdd),
        ]),
      ]),
    );
  }
}

/// Sections of a day's reading, top to bottom, for the reading-depth count (docs/analytics.md).
const kReadSections = ['hours', 'parts', 'areas', 'small', 'why', 'ask', 'people', 'end'];

/// Today's good wish block from your own reading (for sending a wish from someone else's screen).
WishBlock? _ownWish(ProfileController p) {
  final j = Engine.instance?.readings[Engine.instance!.cityToday()];
  return j == null ? null : Reading.fromJson(j).wish;
}

/// "Still finding the right words." under the writing view, only after 10 seconds.
class _SlowLine extends StatefulWidget {
  const _SlowLine({super.key});

  @override
  State<_SlowLine> createState() => _SlowLineState();
}

class _SlowLineState extends State<_SlowLine> {
  Timer? _t;
  bool _slow = false;

  @override
  void initState() {
    super.initState();
    _t = Timer(const Duration(seconds: 10), () {
      if (mounted) setState(() => _slow = true);
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
        opacity: _slow ? 1 : 0,
        duration: SitaraMotion.calm,
        child: Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text('Still finding the right words.',
              textAlign: TextAlign.center, style: SitaraType.body(13, color: SitaraColors.muted)),
        ),
      );
}

/// "A new version of Sitara is ready." Pinned at the bottom of Home while this build is older than
/// the server's minimum (VersionGate). No close button: the old build may stop getting new days.
class _UpdateCard extends StatelessWidget {
  const _UpdateCard();

  @override
  Widget build(BuildContext context) => Positioned(
        left: 16,
        right: 16,
        bottom: 24,
        child: SafeArea(
          top: false,
          child: Material(
            color: SitaraColors.ink,
            borderRadius: BorderRadius.circular(24),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('A new version of Sitara is ready', style: SitaraType.display(22, color: SitaraColors.paper)),
                const SizedBox(height: 6),
                Text('Update to keep your readings coming.',
                    style: SitaraType.body(14, color: SitaraColors.paper.withValues(alpha: 0.7))),
                const SizedBox(height: 14),
                SitaraButton(
                  label: 'Update',
                  dark: true,
                  onPressed: () => launchUrl(Uri.parse(VersionGate.updateUrl), mode: LaunchMode.externalApplication),
                ),
              ]),
            ),
          ),
        ),
      );
}


/// Greeting first (1.0.2, approved by Hitesh 9 Dec 2026, mockup
/// https://claude.ai/artifact/8AV4qHSiokSfyYb6qqqSdv): the reading under the greeting stays hidden
/// while the launch mark fades, then fades in as one piece 300ms later. Only on the arrival itself:
/// a rebuild a moment later (the minute tick) never plays it again.
class _AfterGreeting extends StatefulWidget {
  const _AfterGreeting({required this.enabled, required this.arrival, required this.sliver});
  final bool enabled;

  /// Which arrival this is. Each plays once: a rebuild or remount for the same arrival shows at once.
  final int arrival;
  final Widget sliver;

  static int _played = -1;

  @override
  State<_AfterGreeting> createState() => _AfterGreetingState();
}

class _AfterGreetingState extends State<_AfterGreeting> {
  bool _shown = true;
  bool _playing = false; // this arrival is playing now (not a rebuild of one already played)
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (!widget.enabled || _AfterGreeting._played == widget.arrival) return;
    _AfterGreeting._played = widget.arrival;
    _shown = false;
    _playing = true;
    // The launch mark fades over [SitaraMotion.arrive] once the reading is ready; then a short beat.
    _timer = Timer(SitaraMotion.arrive + SitaraMotion.greetingBeat, () {
      if (mounted) setState(() => _shown = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (!_shown) _AfterGreeting._played = -1; // gone before it showed: let the next one play
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inner = SliverAnimatedOpacity(
      opacity: _shown ? 1 : 0,
      // The lines bring themselves in; the group itself only needs to switch on (1.0.4).
      duration: _playing ? SitaraMotion.quick : SitaraMotion.arrive,
      curve: Curves.easeOutCubic,
      sliver: widget.sliver,
    );
    if (!widget.enabled) return inner; // Yesterday, Tomorrow: their own stagger, as before
    // Playing: each line waits until the reading shows, then rises in turn (1.0.4).
    return RevealAfter(play: _playing, after: SitaraMotion.arrive + SitaraMotion.greetingBeat, child: inner);
  }
}
