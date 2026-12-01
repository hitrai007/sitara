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
import 'home_widgets.dart';

/// Home (D22, D23, D35): headline big, fuller reading below by scrolling, then "Why this" and
/// "What you can do" expanding in place. One screen, one gesture.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.firstReading = false});
  final bool firstReading;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _scroll = ScrollController();
  Future<(Reading, DailyContext, NatalChart)>? _data;
  String? _loadedKey;
  bool _showNotifyAsk = false;
  double _cueOpacity = 1;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final o = (1 - _scroll.offset / 120).clamp(0.0, 1.0);
      if (o != _cueOpacity) setState(() => _cueOpacity = o);
    });
    // D30: ask for notifications right after the first reading lands, not during onboarding.
    if (widget.firstReading) {
      Future.delayed(const Duration(milliseconds: 2600), () {
        if (mounted && ProfileScope.read(context).notificationsAccepted == null) {
          setState(() => _showNotifyAsk = true);
        }
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<(Reading, DailyContext, NatalChart)> _load(ProfileController p) async {
    final persona = p.personaId ?? MockRepository.personasWithTime.first;
    final date = p.mockDate ?? MockRepository.mockDateFor(DateTime.now());
    final results = await Future.wait([
      p.repo.reading(persona, date),
      p.repo.dailyContext(persona, date),
      p.repo.natalChart(persona),
    ]);
    return (
      (results[0] as Reading).personalised(p.name),
      results[1] as DailyContext,
      results[2] as NatalChart,
    );
  }

  void _openFakeDoor(String id, String title, String price) =>
      showFakeDoorSheet(context, id: id, title: title, price: price);

  @override
  Widget build(BuildContext context) {
    final p = ProfileScope.of(context);
    final key = '${p.personaId}|${p.mockDate}|${p.name}';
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
                reading: reading,
                daily: daily,
                natal: natal,
                profile: p,
                cueOpacity: _cueOpacity,
                onFakeDoor: _openFakeDoor,
              ),
              _NotifyAsk(
                visible: _showNotifyAsk,
                onAnswer: (yes) {
                  HapticFeedback.lightImpact();
                  // TODO: request POST_NOTIFICATIONS on Android 13+ and schedule FCM at 7am local.
                  p.update((p) => p.notificationsAccepted = yes);
                  setState(() => _showNotifyAsk = false);
                  if (yes) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: SitaraColors.ink,
                      content: Text('Lovely. See you tomorrow at 7.', style: SitaraType.body(14, color: SitaraColors.paper)),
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

class _ReadingView extends StatelessWidget {
  const _ReadingView({
    required this.scroll,
    required this.reading,
    required this.daily,
    required this.natal,
    required this.profile,
    required this.cueOpacity,
    required this.onFakeDoor,
  });

  final ScrollController scroll;
  final Reading reading;
  final DailyContext daily;
  final NatalChart natal;
  final ProfileController profile;
  final double cueOpacity;
  final void Function(String id, String title, String price) onFakeDoor;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final sunSign = p.dob != null ? tropicalSunSign(p.dob!) : natal.sunSignTropical;
    final moonSign = p.moonSign ?? natal.moonSign ?? '';
    final cityHour = daily.sunrise != null ? LocalClock.fromIso(daily.sunrise!).hour : 7;
    final screenH = MediaQuery.sizeOf(context).height;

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
                _TopBar(daily: daily, profile: p),
                if (kDebugMode) _DebugBar(profile: p),
                // Above the fold: greeting, headline, summary.
                ConstrainedBox(
                  constraints: BoxConstraints(minHeight: screenH * 0.58),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 32),
                      FadeRise(
                        child: Text('${greetingFor(cityHour)}${p.name.isNotEmpty ? ', ${p.name}' : ''}',
                            style: SitaraType.body(16, color: SitaraColors.muted)),
                      ),
                      const SizedBox(height: 16),
                      FadeRise(
                        delay: const Duration(milliseconds: 250),
                        child: Text(reading.headline, style: SitaraType.display(38)),
                      ),
                      const SizedBox(height: 20),
                      FadeRise(
                        delay: const Duration(milliseconds: 600),
                        child: Text(reading.summary, style: SitaraType.body(18, color: SitaraColors.inkSoft)),
                      ),
                      const SizedBox(height: 40),
                      Opacity(
                        opacity: cueOpacity,
                        child: FadeRise(
                          delay: const Duration(milliseconds: 1400),
                          child: const Center(
                            child: Icon(Icons.keyboard_arrow_down_rounded, color: SitaraColors.muted),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // The fuller reading, revealed by scrolling (no read-more button).
                for (final para in reading.body)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: Text(para, style: SitaraType.body(16.5, height: 1.65)),
                  ),
                const SizedBox(height: 20),
                if (reading.segments.length > 1) ...[
                  DayShape(segments: reading.segments),
                  const SizedBox(height: 32),
                ],
                WindowsCard(
                  best: daily.hasWindows ? reading.best : null,
                  avoid: daily.hasWindows ? reading.avoid : null,
                  cityName: daily.city.name,
                ),
                const SizedBox(height: 32),
                AreaList(areas: reading.areas, headlineArea: reading.headlineArea),
                const SizedBox(height: 28),
                const Divider(height: 1, color: SitaraColors.paperDeep),
                ExpandSection(
                  title: 'Why this prediction for you?',
                  child: WhyContent(
                    sunSign: sunSign,
                    moonSign: moonSign,
                    risingSign: natal.lagnaSign,
                    why: reading.why,
                  ),
                ),
                ExpandSection(
                  title: 'What can you do?',
                  child: RemedyContent(
                    remedies: reading.remedies,
                    callback: reading.remedyCallback,
                    onFakeDoor: onFakeDoor,
                  ),
                ),
                const SizedBox(height: 36),
                const SectionLabel('Coming soon'),
                const SizedBox(height: 12),
                FakeDoorTile(
                  id: 'muhurat',
                  title: 'Find a muhurat',
                  subtitle: 'The best time for a big day',
                  price: Prices.muhurat,
                  onTap: onFakeDoor,
                ),
                const SizedBox(height: 10),
                FakeDoorTile(
                  id: 'compatibility',
                  title: 'Check compatibility',
                  subtitle: 'How two charts get along',
                  price: Prices.compatibility,
                  onTap: onFakeDoor,
                ),
                if (!p.timeKnown) ...[
                  const SizedBox(height: 28),
                  _MakeItPersonal(
                    // TODO: open the birth time step from settings. For now, say it is coming.
                    onTap: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: SitaraColors.ink,
                      content: Text('Editing your birth details arrives in the next build.',
                          style: SitaraType.body(14, color: SitaraColors.paper)),
                    )),
                  ),
                ],
                const SizedBox(height: 56),
                Center(
                  child: Text('Sitara', style: SitaraType.display(18, color: SitaraColors.muted, weight: FontWeight.w300)),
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

class _TopBar extends StatelessWidget {
  const _TopBar({required this.daily, required this.profile});
  final DailyContext daily;
  final ProfileController profile;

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
          // D32: sound off by default, a subtle toggle. No audio is wired up yet.
          IconButton(
            tooltip: profile.soundOn ? 'Sound on' : 'Sound off',
            onPressed: () {
              HapticFeedback.selectionClick();
              profile.update((p) => p.soundOn = !p.soundOn);
            },
            icon: Icon(
              profile.soundOn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
              size: 20,
              color: SitaraColors.muted,
            ),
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

/// Rules doc: nudge date-only users toward a time range, since their reading is shared.
class _MakeItPersonal extends StatelessWidget {
  const _MakeItPersonal({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: SitaraColors.dusk.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Make this more yours', style: SitaraType.display(20)),
          const SizedBox(height: 6),
          Text('Even a rough birth time, like "morning", lets Sitara read your day instead of your Moon sign\'s.',
              style: SitaraType.body(15)),
          const SizedBox(height: 8),
          QuietButton(label: 'Add a birth time', onPressed: onTap, color: SitaraColors.dusk),
        ],
      ),
    );
  }
}

/// D30: "Get this every morning at 7?" as a soft card, not a cold OS prompt.
class _NotifyAsk extends StatelessWidget {
  const _NotifyAsk({required this.visible, required this.onAnswer});
  final bool visible;
  final ValueChanged<bool> onAnswer;

  @override
  Widget build(BuildContext context) {
    return AnimatedPositioned(
      duration: SitaraMotion.slow,
      curve: SitaraMotion.ease,
      left: 16,
      right: 16,
      bottom: visible ? 24 : -260,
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
                Text('Get this every morning at 7?', style: SitaraType.display(22, color: SitaraColors.paper)),
                const SizedBox(height: 6),
                Text('One short line about your day, before it begins.',
                    style: SitaraType.body(14, color: SitaraColors.paper.withValues(alpha: 0.7))),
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
