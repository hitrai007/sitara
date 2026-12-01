import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../core/time_format.dart';
import '../../core/zodiac.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../state/profile.dart';
import '../../widgets/common.dart';
import 'package:url_launcher/url_launcher.dart';

import '../people/day_for_sheet.dart';
import '../people/details_form.dart';
import '../settings/settings_sheet.dart';
import 'home_widgets.dart';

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

class _HomeScreenState extends State<HomeScreen> {
  final _scroll = ScrollController();
  final _remedyKey = GlobalKey();
  Future<(Reading, DailyContext, NatalChart)>? _data;
  String? _loadedKey;
  bool _showNotifyAsk = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_maybeAskForNotifications);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// D30, revised 2 Dec 2026: ask only once someone has read down to "What can you do". At most
  /// once per session, and at most twice ever (TODO: persist the count across launches).
  void _maybeAskForNotifications() {
    final p = ProfileScope.read(context);
    if (_showNotifyAsk || p.notificationsAccepted == true || p.notifyAskedThisSession || p.notifyAsks >= 2) return;
    final box = _remedyKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return;
    final top = box.localToGlobal(Offset.zero).dy;
    if (top < MediaQuery.sizeOf(context).height * 0.75) {
      p.update((p) {
        p.notifyAskedThisSession = true;
        p.notifyAsks++;
      });
      setState(() => _showNotifyAsk = true);
    }
  }

  Future<(Reading, DailyContext, NatalChart)> _load(ProfileController p) async {
    final person = p.activePerson;
    final persona = person?.personaId ?? p.personaId ?? MockRepository.personasWithTime.first;
    final date = p.mockDate ?? MockRepository.mockDateFor(DateTime.now());
    final results = await Future.wait([
      p.repo.reading(persona, date),
      p.repo.dailyContext(persona, date),
      p.repo.natalChart(persona),
    ]);
    return (
      (results[0] as Reading).personalised(person?.name ?? p.name),
      results[1] as DailyContext,
      results[2] as NatalChart,
    );
  }

  void _openFakeDoor(String id, String title) => showFakeDoorSheet(context, id: id, title: title);

  /// Edit the details the reading is built on, for you or for the person being viewed.
  Future<void> _editDetails() async {
    final p = ProfileScope.read(context);
    final person = p.activePerson;
    final details = await openDetailsForm(
      context,
      title: person == null ? 'Your details' : '${person.name}\'s details',
      askName: person != null,
      initial: person == null
          ? BirthDetails(
              name: p.name,
              dob: p.dob ?? DateTime(1995, 1, 15),
              timeKnown: p.timeKnown,
              time: p.birthTime,
              place: p.birthPlace)
          : BirthDetails(
              name: person.name,
              dob: person.dob,
              timeKnown: person.timeKnown(),
              time: person.birthTime,
              place: person.birthPlace),
    );
    if (details == null || !mounted) return;
    p.update((p) {
      final persona = MockRepository.personaFor(dob: details.dob, timeKnown: details.timeKnown);
      if (person == null) {
        p.dob = details.dob;
        p.timeMode = details.timeKnown ? BirthTimeMode.exact : BirthTimeMode.unknown;
        p.birthTime = details.time;
        p.birthPlace = details.place;
        p.personaId = persona;
        p.moonSign = null;
      } else {
        person
          ..name = details.name.isEmpty ? person.name : details.name
          ..dob = details.dob
          ..timeMode = details.timeKnown ? BirthTimeMode.exact : BirthTimeMode.unknown
          ..birthTime = details.time
          ..birthPlace = details.place
          ..personaId = persona;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: SitaraColors.ink,
      content: Text('Your reading has been updated.', style: SitaraType.body(14, color: SitaraColors.paper)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final p = ProfileScope.of(context);
    final person = p.activePerson;
    final key = '${person?.personaId ?? p.personaId}|${p.mockDate}|${person?.name ?? p.name}|${person?.id}';
    if (_loadedKey != key) {
      _loadedKey = key;
      _data = _load(p);
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: SitaraColors.paper,
      ),
      child: Scaffold(
        body: FutureBuilder<(Reading, DailyContext, NatalChart)>(
          future: _data,
          builder: (context, snap) {
            if (snap.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text('We could not open today\'s reading. Please try again in a moment.',
                      textAlign: TextAlign.center, style: SitaraType.body(16)),
                ),
              );
            }
            if (!snap.hasData) return const SizedBox.shrink();
            final (reading, daily, natal) = snap.data!;
            return Stack(
              children: [
                _ReadingView(
                  scroll: _scroll,
                  remedyKey: _remedyKey,
                  reading: reading,
                  daily: daily,
                  natal: natal,
                  profile: p,
                  onFakeDoor: _openFakeDoor,
                  onEdit: _editDetails,
                ),
                _NotifyAsk(
                  visible: _showNotifyAsk,
                  hour: reading.best == null ? null : LocalClock.fromIso(reading.best!.window.start).format(),
                  onAnswer: (yes) {
                    HapticFeedback.lightImpact();
                    // TODO: request POST_NOTIFICATIONS on Android 13+ and schedule FCM at 7am local.
                    p.update((p) => p.notificationsAccepted = yes);
                    setState(() => _showNotifyAsk = false);
                    if (yes) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        behavior: SnackBarBehavior.floating,
                        backgroundColor: SitaraColors.ink,
                        content: Text('Done. Tomorrow\'s good hour will reach you at 7am.',
                            style: SitaraType.body(14, color: SitaraColors.paper)),
                      ));
                    }
                  },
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
    required this.scroll,
    required this.remedyKey,
    required this.reading,
    required this.daily,
    required this.natal,
    required this.profile,
    required this.onFakeDoor,
    required this.onEdit,
  });

  final ScrollController scroll;
  final GlobalKey remedyKey;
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
    final state = daily.sunrise == null
        ? HourState.before
        : hourStateFor(reading, cityMinutesNow(daily.sunrise!, debugOverride: p.debugMinutes));
    final headline =
        state == HourState.after && reading.laterHeadline != null ? reading.laterHeadline! : reading.headline;
    final under = switch (state) {
      HourState.during when reading.during != null => reading.during!,
      HourState.after when reading.laterSummary != null => reading.laterSummary!,
      _ => reading.summary,
    };
    final name = person?.name ?? p.name;

    return CustomScrollView(
      controller: scroll,
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverSafeArea(
          bottom: false,
          sliver: SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            sliver: SliverList.list(
              children: [
                _TopBar(daily: daily),
                if (kDebugMode) _DebugBar(profile: p),
                const SizedBox(height: 48),
                // The name, no time of day (2 Dec 2026). Tap to see someone else's day.
                FadeRise(
                  child: GestureDetector(
                    onTap: () => showDayForSheet(context),
                    behavior: HitTestBehavior.opaque,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(person == null ? (name.isEmpty ? 'Your day' : name) : '$name\'s day',
                            style: SitaraType.body(15, color: SitaraColors.muted)),
                        const SizedBox(width: 4),
                        const Icon(Icons.expand_more_rounded, size: 18, color: SitaraColors.muted),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                FadeRise(
                  delay: const Duration(milliseconds: 250),
                  child: Text.rich(TextSpan(children: timeSpans(headline, SitaraType.display(34)))),
                ),
                const SizedBox(height: 16),
                FadeRise(
                  delay: const Duration(milliseconds: 600),
                  child: Text.rich(
                      TextSpan(children: timeSpans(under, SitaraType.body(17, color: SitaraColors.inkSoft)))),
                ),
                const SizedBox(height: 56),
                FadeRise(
                  delay: const Duration(milliseconds: 900),
                  child: HourBlock(
                    best: daily.hasWindows ? reading.best : null,
                    // A window to leave empty is only worth showing while it is still ahead.
                    avoid: daily.hasWindows && reading.avoid != null && daily.sunrise != null &&
                            !_isPast(reading.avoid!.window.end, cityMinutesNow(daily.sunrise!, debugOverride: p.debugMinutes))
                        ? reading.avoid
                        : null,
                    cityName: daily.city.name,
                    showCity: daily.sunrise != null && !sameOffsetAsPhone(daily.sunrise!),
                    bestLabel: switch (state) {
                      HourState.after => 'Earlier',
                      HourState.during => 'Now',
                      HourState.before => 'Best hour',
                    },
                  ),
                ),
                // Below the fold: optional, quieter.
                const SizedBox(height: 72),
                if (reading.chapters.isNotEmpty) ...[
                  ChapterList(chapters: reading.chapters),
                  const SizedBox(height: 28),
                ],
                if (reading.areas.isNotEmpty) ...[
                  AreaList(areas: reading.areas),
                  const SizedBox(height: 24),
                ],
                Divider(key: remedyKey, height: 1, color: SitaraColors.paperDeep),
                ExpandSection(
                  title: reading.remedyHeading,
                  child: RemedyContent(
                    remedies: reading.remedies,
                    callback: reading.remedyCallback,
                    intro: reading.remedyIntro,
                  ),
                ),
                ExpandSection(
                  title: 'Why this prediction for you?',
                  child: WhyContent(
                    sunSign: sunSign,
                    moonSign: moonSign,
                    why: reading.why,
                    basedOn: basedOn,
                    onEdit: onEdit,
                    timeKnown: timeKnown,
                  ),
                ),
                if (person != null) _GetSitara(key: ValueKey(person.id), person: person, profile: p),
                const SizedBox(height: 48),
                const SectionLabel('Coming soon'),
                const SizedBox(height: 12),
                FakeDoorTile(
                  id: 'muhurat',
                  title: 'When should you do the big thing?',
                  subtitle: 'A wedding, a move, a new job. We will tell you which day will hold it.',
                  onTap: onFakeDoor,
                ),
                const SizedBox(height: 10),
                FakeDoorTile(
                  id: 'compatibility',
                  title: 'What will you two be like on an ordinary Tuesday?',
                  subtitle: 'Not destiny. How you actually get on.',
                  onTap: onFakeDoor,
                ),
                const SizedBox(height: 56),
                Center(
                  child: Text('Sitara',
                      style: SitaraType.display(18, color: SitaraColors.muted, weight: FontWeight.w300)),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ],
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
  late final bool _show = !widget.profile.getSitaraShown.contains(widget.person.id);

  @override
  void initState() {
    super.initState();
    if (_show) widget.profile.getSitaraShown.add(widget.person.id);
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

class _TopBar extends StatelessWidget {
  const _TopBar({required this.daily});
  final DailyContext daily;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${formatContractDate(daily.date)}  ·  ${daily.city.name}',
              style: SitaraType.body(13, color: SitaraColors.muted),
            ),
          ),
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
class _NotifyAsk extends StatelessWidget {
  const _NotifyAsk({required this.visible, required this.hour, required this.onAnswer});
  final bool visible;
  final String? hour;
  final ValueChanged<bool> onAnswer;

  @override
  Widget build(BuildContext context) {
    return AnimatedPositioned(
      duration: SitaraMotion.slow,
      curve: SitaraMotion.ease,
      left: 16,
      right: 16,
      bottom: visible ? 24 : -280,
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
                Text('Want your good hour each day?', style: SitaraType.display(22, color: SitaraColors.paper)),
                const SizedBox(height: 6),
                Text(
                  hour == null
                      ? 'A short note at 7am, so you know it before the day fills up.'
                      : 'Today it is $hour. A short note at 7am tells you tomorrow\'s, before the day fills up.',
                  style: SitaraType.body(14, color: SitaraColors.paper.withValues(alpha: 0.7)),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: SitaraButton(label: 'Yes, please', dark: true, onPressed: () => onAnswer(true))),
                    const SizedBox(width: 8),
                    QuietButton(
                      label: 'Not now',
                      color: SitaraColors.paper.withValues(alpha: 0.7),
                      onPressed: () => onAnswer(false),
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
