import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../data/cities.dart';
import '../../data/models.dart';
import '../../state/profile.dart';
import '../../widgets/common.dart';

/// Calm wheel pickers, themed in Sitara's type.
///
/// The [RepaintBoundary] keeps the wheels' entrance smooth (1.0.2, 10 Dec 2026). The wheels rise and
/// fade in with the rest of the step (`FadeRise` in `StepLayout`), and the rise moves its child by
/// repainting it. Each wheel is a 3D cylinder with a magnified middle row, so without a boundary the
/// phone redrew all three wheels from scratch on every frame of the ~1 s rise, which dropped frames on
/// Hitesh's Galaxy S24 Ultra on both the date and the time screen. With it the wheels are drawn once and
/// the rise only moves that picture; they redraw only when they scroll.
Widget _wheelTheme(Widget child) => RepaintBoundary(
      child: CupertinoTheme(
        data: CupertinoThemeData(
          textTheme: CupertinoTextThemeData(dateTimePickerTextStyle: SitaraType.display(22)),
        ),
        child: child,
      ),
    );

class DobStep extends StatefulWidget {
  const DobStep({super.key, required this.onBack, required this.onNext});
  final VoidCallback onBack;
  final VoidCallback onNext;

  @override
  State<DobStep> createState() => _DobStepState();
}

class _DobStepState extends State<DobStep> {
  late DateTime _dob = ProfileScope.read(context).dob ?? DateTime(1995, 1, 15);

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return StepLayout(
      step: 2,
      onBack: widget.onBack,
      question: 'When were you born?',
      hint: ProfileScope.read(context).prefilledBy != null
          ? 'From ${ProfileScope.read(context).prefilledBy}\'s entry. You can change it.'
          : 'Your date of birth tells us your Sun sign.',
      action: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SitaraButton(
            label: 'Continue',
            onPressed: () {
              ProfileScope.read(context).update((p) => p.dob = _dob);
              widget.onNext();
            },
          ),
          const SizedBox(height: 16),
          // D12 and D83: consent before any birth detail is kept, as one quiet line that says where
          // they are kept, why, and how to undo it (wording approved 4 Dec 2026). It moved here from
          // the welcome screen in 1.0.5 (15 Dec 2026): this is the first screen that asks for a birth
          // detail, so Continue here is the agreement (onboarding_flow.dart). "Settings" is tinted,
          // not a link, so Continue stays the only action.
          Text.rich(
            TextSpan(children: [
              const TextSpan(
                  text: 'By continuing, you agree that your birth details are kept in your private '
                      'account so Sitara can write your day. Delete them any time in '),
              TextSpan(text: 'Settings', style: SitaraType.body(12, color: SitaraColors.dusk)),
              const TextSpan(text: '.'),
            ]),
            textAlign: TextAlign.center,
            style: SitaraType.body(12, color: SitaraColors.inkSoft, height: 1.45),
          ),
        ],
      ),
      child: SizedBox(
        height: 220,
        child: _wheelTheme(CupertinoDatePicker(
          mode: CupertinoDatePickerMode.date,
          dateOrder: DatePickerDateOrder.dmy,
          initialDateTime: _dob,
          minimumDate: DateTime(1920),
          maximumDate: DateTime(now.year, now.month, now.day),
          onDateTimeChanged: (d) {
            HapticFeedback.selectionClick();
            // No setState: nothing on screen depends on it, and rebuilding the whole step on every
            // tick of the wheel dropped frames (v0.9.7).
            _dob = d;
          },
        )),
      ),
    );
  }
}

class TimeStep extends StatefulWidget {
  const TimeStep({super.key, required this.onBack, required this.onNext, required this.onDontKnow});
  final VoidCallback onBack;
  final VoidCallback onNext;
  final VoidCallback onDontKnow;

  @override
  State<TimeStep> createState() => _TimeStepState();
}

class _TimeStepState extends State<TimeStep> {
  late TimeOfDay _time = ProfileScope.read(context).birthTime ?? const TimeOfDay(hour: 7, minute: 30);

  @override
  Widget build(BuildContext context) {
    return StepLayout(
      step: 3,
      onBack: widget.onBack,
      question: 'What time were you born?',
      hint: 'This tells us where the Moon was. Your birth certificate or family may know.',
      secondary: QuietButton(
        label: "I don't know my birth time",
        onPressed: widget.onDontKnow,
        color: SitaraColors.dusk,
      ),
      action: SitaraButton(
        label: 'Continue',
        onPressed: () {
          ProfileScope.read(context).update((p) {
            p.timeMode = BirthTimeMode.exact;
            p.birthTime = _time;
            p.birthRange = null;
          });
          widget.onNext();
        },
      ),
      child: SizedBox(
        height: 220,
        child: _wheelTheme(CupertinoDatePicker(
          mode: CupertinoDatePickerMode.time,
          use24hFormat: false,
          initialDateTime: DateTime(2000, 1, 1, _time.hour, _time.minute),
          onDateTimeChanged: (d) {
            HapticFeedback.selectionClick();
            _time = TimeOfDay(hour: d.hour, minute: d.minute); // no rebuild per tick (v0.9.7)
          },
        )),
      ),
    );
  }
}

/// D9, D31: the "I don't know" path. A rough range still helps; date only is fine too.
class TimeUnknownStep extends StatefulWidget {
  const TimeUnknownStep({super.key, required this.onBack, required this.onNext});
  final VoidCallback onBack;
  final VoidCallback onNext;

  @override
  State<TimeUnknownStep> createState() => _TimeUnknownStepState();
}

class _TimeUnknownStepState extends State<TimeUnknownStep> {
  BirthTimeRange? _range;
  bool _noIdea = false;

  @override
  Widget build(BuildContext context) {
    final chosen = _range != null || _noIdea;
    return StepLayout(
      step: 3,
      onBack: widget.onBack,
      question: 'That is okay.',
      hint: 'Many people do not know. A rough idea still makes your readings more personal, '
          'and you can add the exact time later.',
      action: SitaraButton(
        label: 'Continue',
        onPressed: chosen
            ? () {
                ProfileScope.read(context).update((p) {
                  p.birthTime = null;
                  p.birthRange = _range;
                  p.timeMode = _noIdea ? BirthTimeMode.unknown : BirthTimeMode.range;
                });
                widget.onNext();
              }
            : null,
      ),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          for (final r in BirthTimeRange.values)
            _ChoiceTile(
              title: r.label,
              subtitle: r.hint,
              selected: _range == r,
              onTap: () => setState(() {
                _range = r;
                _noIdea = false;
              }),
            ),
          _ChoiceTile(
            title: 'I have no idea',
            subtitle: 'We will read from your date alone',
            selected: _noIdea,
            onTap: () => setState(() {
              _noIdea = true;
              _range = null;
            }),
          ),
        ],
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({required this.title, required this.subtitle, required this.selected, required this.onTap});
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: SitaraMotion.quick,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: selected ? SitaraColors.ink : Colors.transparent,
            border: Border.all(color: selected ? SitaraColors.ink : SitaraColors.paperDeep),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: SitaraType.body(16,
                            color: selected ? SitaraColors.paper : SitaraColors.ink, weight: FontWeight.w500)),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: SitaraType.body(13,
                            color: selected ? SitaraColors.paper.withValues(alpha: 0.7) : SitaraColors.muted)),
                  ],
                ),
              ),
              AnimatedOpacity(
                duration: SitaraMotion.quick,
                opacity: selected ? 1 : 0,
                child: const Icon(Icons.check_rounded, color: SitaraColors.paper, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Birth place and current location share one searchable list (D11 placeholder list for now).
class PlaceStep extends StatefulWidget {
  const PlaceStep._({required this.isBirth, required this.onBack, required this.onNext});
  factory PlaceStep.birth({required VoidCallback onBack, required VoidCallback onNext}) =>
      PlaceStep._(isBirth: true, onBack: onBack, onNext: onNext);
  factory PlaceStep.current({required VoidCallback onBack, required VoidCallback onNext}) =>
      PlaceStep._(isBirth: false, onBack: onBack, onNext: onNext);

  final bool isBirth;
  final VoidCallback onBack;
  final VoidCallback onNext;

  @override
  State<PlaceStep> createState() => _PlaceStepState();
}

class _PlaceStepState extends State<PlaceStep> {
  final _search = TextEditingController();
  List<City> _all = const [];
  Place? _selected;

  @override
  void initState() {
    super.initState();
    final p = ProfileScope.read(context);
    _selected = widget.isBirth ? p.birthPlace : p.currentPlace;
    loadCities().then((c) {
      if (mounted) setState(() => _all = c);
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Place> get _matches {
    final q = _search.text.trim().toLowerCase();
    // Empty search shows only the current pick: no list of the world's biggest cities.
    if (q.isEmpty) return [if (_selected != null && _selected!.name != ProfileScope.read(context).birthPlace?.name) _selected!];
    return searchCities(_all, q, prefer: countryOf(ProfileScope.read(context).birthPlace));
  }

  void _choose(Place place) {
    HapticFeedback.selectionClick();
    FocusScope.of(context).unfocus();
    setState(() => _selected = place);
  }

  @override
  Widget build(BuildContext context) {
    final p = ProfileScope.of(context);
    final birth = p.birthPlace;
    return StepLayout(
      step: widget.isBirth ? 4 : 5,
      onBack: widget.onBack,
      question: widget.isBirth ? 'Where were you born?' : 'Where are you now?',
      hint: widget.isBirth
          ? (p.prefilledBy != null && p.birthPlace != null
              ? 'From ${p.prefilledBy}\'s entry. You can change it.'
              : 'The town or city is enough.')
          : 'Your best hours each day depend on sunrise where you live. You can change this when you travel.',
      action: SitaraButton(
        label: widget.isBirth ? 'Continue' : 'Show me my day',
        onPressed: _selected == null
            ? null
            : () {
                p.update((p) {
                  if (widget.isBirth) {
                    p.birthPlace = _selected;
                  } else {
                    p.currentPlace = _selected;
                  }
                });
                widget.onNext();
              },
      ),
      child: Column(
        children: [
          TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            style: SitaraType.body(17, color: SitaraColors.ink),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search_rounded, color: SitaraColors.muted),
              hintText: 'Search a city',
              hintStyle: SitaraType.body(17, color: SitaraColors.muted),
              filled: true,
              fillColor: SitaraColors.paperDeep.withValues(alpha: 0.6),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                if (!widget.isBirth && birth != null && _search.text.isEmpty)
                  _PlaceTile(
                    title: 'Same as where I was born',
                    subtitle: birth.name,
                    selected: _selected?.name == birth.name,
                    onTap: () => _choose(birth),
                  ),
                for (final c in _matches)
                  _PlaceTile(
                    title: c.name.split(', ').first,
                    subtitle: c.name.split(', ').skip(1).join(', '),
                    selected: _selected?.name == c.name,
                    onTap: () => _choose(c),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaceTile extends StatelessWidget {
  const _PlaceTile({required this.title, required this.subtitle, required this.selected, required this.onTap});
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      onTap: onTap,
      title: Text(title, style: SitaraType.body(16, color: SitaraColors.ink, weight: FontWeight.w500)),
      subtitle: Text(subtitle, style: SitaraType.body(13, color: SitaraColors.muted)),
      trailing: AnimatedOpacity(
        duration: SitaraMotion.quick,
        opacity: selected ? 1 : 0,
        child: const Icon(Icons.check_rounded, color: SitaraColors.ink),
      ),
    );
  }
}
