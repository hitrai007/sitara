import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/share_sheet.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme.dart';
import '../../core/time_format.dart';
import '../../data/models.dart';
import '../../services/analytics.dart';
import '../../services/engine.dart';
import '../../services/invites.dart';
import '../../state/profile.dart';
import '../../widgets/common.dart';
import 'friend_screen.dart' show inviterDetails;

// Asking someone for their birth time (6 Dec 2026, docs/good-wish.md section "Invites"). Two
// stories, two messages, picked by where the person taps:
//   1. "birth_time": you added Riya without a birth time ("Ask Riya" on Riya's screen). The message
//      says you added the birth date and asks for the time. Riya's birth date and place travel with
//      the invite, so Riya only adds the time.
//   2. "new": a friend you have not added ("Find our hour" in the share menu). The message shows
//      your good hour and asks for theirs.
// The message goes as text only (words plus link), so no app can drop the link. The card below is
// uploaded as the link's preview image (sitara.today/i/CODE serves it to WhatsApp, iMessage and
// others). It shows only your first name and your good hour.

/// Your good hour for the invite: today's if it has not ended, otherwise tomorrow's, otherwise null
/// (the time sentence is then left out).
({String when, TimeWindow hour, String city})? myHourForInvite(ProfileController p) {
  if (!Engine.servesSelf(p)) return null;
  final e = Engine.instance!;
  final now = DateTime.now();
  final city = (p.currentPlace?.name ?? '').split(', ').first;
  for (final (label, date) in [('today', e.cityToday()), ('tomorrow', e.cityTomorrow())]) {
    final j = e.readings[date];
    // The written reading, or (v0.9.7) the facts that arrive about a second before it, so the sheet
    // can show tomorrow's hour while tomorrow is still being written.
    final window = j != null
        ? Reading.fromJson(j).best?.window
        : TimeWindow.maybe((e.facts[date]?['good_hour'] as Map?)?.cast<String, dynamic>());
    if (window == null) continue;
    if (DateTime.parse(window.end).isAfter(now)) return (when: label, hour: window, city: city);
  }
  return null;
}

String inviteMessage({required String story, String? friendName, required String link, ({String when, TimeWindow hour, String city})? mine}) {
  if (story == 'birth_time') {
    // First name only (Hitesh, 6 Dec 2026): people type full names ("Hitesh Rai Rajwania").
    final hi = friendName == null ? '' : InviteService.firstName(friendName);
    return 'Hi ${hi.isEmpty ? 'there' : hi}, I\'ve been using an app called Sitara that shows the best hours in each day. '
        'I added your birth date to find the hours that suit us both. For the exact hour it needs your birth time. '
        'Could you add it here? I won\'t see it. $link';
  }
  final hourLine = mine == null ? '' : ' My good hour ${mine.when} is ${formatSpan(mine.hour.start, mine.hour.end)}.';
  // "I won't see your birth time" (not "birth details"): the date and place you add do reach the
  // person who invited you, so they can see your day; the time never does.
  return 'I\'ve been using Sitara, an app that shows the best hour in each day.$hourLine '
      'Want to find an hour that suits us both? Add your birth details here. I won\'t see your birth time. $link';
}

/// Opens the invite sheet. [person]: someone you added (story 1 when their birth time is missing).
Future<void> showInviteComposer(BuildContext context, {Person? person}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: SitaraColors.paper,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => SheetClose(child: _InviteComposer(person: person)),
  );
}

class _InviteComposer extends StatefulWidget {
  const _InviteComposer({this.person});
  final Person? person;

  @override
  State<_InviteComposer> createState() => _InviteComposerState();
}

class _InviteComposerState extends State<_InviteComposer> {
  final _card = GlobalKey();
  bool _busy = false;

  /// v0.9.7 (Richa's fresh iPhone, 6 Dec 2026): late in the day today's hour is over, and Tomorrow is
  /// written only when its tab is tapped (D96), so the card had no hour and showed a lone "You ?".
  /// Opening the sheet now asks for tomorrow, exactly like tapping Tomorrow; its good hour arrives
  /// with the facts in about a second and the card updates. Offline, the card shows its no-hour form.
  @override
  void initState() {
    super.initState();
    final p = ProfileScope.read(context);
    if (myHourForInvite(p) == null && Engine.servesSelf(p)) unawaited(Engine.instance!.ensureTomorrow());
  }

  /// Send waits at most 5 seconds for that hour, so the uploaded preview card and the message carry it.
  Future<void> _waitForHour(ProfileController p) async {
    if (!Engine.servesSelf(p)) return;
    for (var i = 0; i < 20 && myHourForInvite(p) == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    if (mounted) setState(() {});
    await WidgetsBinding.instance.endOfFrame; // let the card repaint before it is captured
  }

  String get _story => widget.person != null && !widget.person!.joined && !widget.person!.timeKnown() ? 'birth_time' : 'new';

  Future<void> _send() async {
    final p = ProfileScope.read(context);
    final f = widget.person;
    setState(() => _busy = true);
    try {
      await _waitForHour(p);
      // One code per person you added (kept, so a join finds them); a fresh one for a new friend.
      final code = f?.inviteCode ?? InviteService.newCode();
      if (f != null && f.inviteCode == null) p.update((_) => f.inviteCode = code);
      final prefill = _story == 'birth_time' && f != null
          ? {'dob': f.dob.toIso8601String(), if (f.birthPlace != null) 'birthPlace': f.birthPlace!.toJson()}
          : null;
      await InviteService.create(code, p.name, inviterDetails(p), story: _story, prefill: prefill);
      // The preview card, best effort: without it the link shows Sitara's general image.
      final box = _card.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (box != null) {
        final img = await box.toImage(pixelRatio: 1200 / box.size.width);
        final bytes = (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
        await _upload(code, bytes);
      }
      final mine = myHourForInvite(p);
      final link = '${InviteService.shareLink(code, p.name)}${InviteService.shareLink(code, p.name).contains('?') ? '&' : '?'}s=${_story == 'birth_time' ? 'b' : 'n'}';
      final text = inviteMessage(story: _story, friendName: f?.name, link: link, mine: mine);
      final res = await Share.share(text, sharePositionOrigin: mounted ? shareOrigin(context) : null);
      if (res.status != ShareResultStatus.dismissed) {
        Analytics.log('invite_sent', {'story': _story, 'with_hour': _story == 'new' && mine != null});
        if (mounted) Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) shareFailed(context, e, 'invite');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static Future<void> _upload(String code, List<int> bytes) async {
    try {
      await Supabase.instance.client.storage.from('invite-cards').uploadBinary(
            '$code.png',
            bytes is Uint8List ? bytes : Uint8List.fromList(bytes),
            fileOptions: const FileOptions(contentType: 'image/png', upsert: true),
          ).timeout(const Duration(seconds: 6));
    } catch (e) {
      debugPrint('Sitara invite card: not uploaded ($e)');
      Analytics.error('card_upload', 'upload_failed');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = ProfileScope.of(context);
    if (Engine.on) {
      // Rebuild when tomorrow's facts or reading arrive (initState asked for them).
      return ValueListenableBuilder<int>(
          valueListenable: Engine.instance!.generation, builder: (context, _, __) => _sheet(context, p));
    }
    return _sheet(context, p);
  }

  Widget _sheet(BuildContext context, ProfileController p) {
    final f = widget.person;
    final mine = myHourForInvite(p);
    final w = MediaQuery.sizeOf(context).width - 56;
    final preview = inviteMessage(story: _story, friendName: f?.name, link: 'sitara.today/i/…', mine: mine);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 0, 28, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_story == 'birth_time' ? 'Ask ${f!.name} for a birth time' : 'Find our hour', style: SitaraType.display(26)),
          const SizedBox(height: 10),
          Text(
            _story == 'birth_time'
                ? 'With ${f!.name}\'s birth time, Sitara can find the exact hour you share. ${f.name} adds it in Sitara, and you won\'t see it.'
                : 'Send a link. When your friend adds their birth details, Sitara finds the hour that suits you both.',
            style: SitaraType.body(15, color: SitaraColors.inkSoft),
          ),
          const SizedBox(height: 18),
          RepaintBoundary(key: _card, child: InviteCardImage(width: w, from: p.name, mine: mine, askTime: _story == 'birth_time')),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: SitaraColors.paperDeep.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(16)),
            child: Text(preview, style: SitaraType.body(14, color: SitaraColors.ink)),
          ),
          const SizedBox(height: 18),
          SitaraButton(label: _busy ? 'Getting it ready' : 'Send', onPressed: _busy ? null : _send),
          const SizedBox(height: 8),
          Center(
            child: Text('Opens your phone\'s share options. You can change the words before sending.',
                textAlign: TextAlign.center, style: SitaraType.body(12.5, color: SitaraColors.muted)),
          ),
        ]),
      ),
    );
  }
}

/// The link preview card (1.91:1, the size WhatsApp and iMessage show): your first name and good
/// hour, and a question mark for theirs. Nothing about the friend.
class InviteCardImage extends StatelessWidget {
  const InviteCardImage({super.key, required this.width, required this.from, required this.mine, required this.askTime});
  final double width;
  final String from;
  final ({String when, TimeWindow hour, String city})? mine;
  final bool askTime;

  @override
  Widget build(BuildContext context) {
    final w = width;
    final name = InviteService.firstName(from);
    Widget row(String who, String value, {bool accent = false, String? note}) => Padding(
          padding: EdgeInsets.only(top: w * 0.022),
          child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
            SizedBox(width: w * 0.3, child: Text(who, style: SitaraType.body(w * 0.04, color: SitaraColors.inkSoft))),
            Text(value, style: SitaraType.display(w * 0.06, color: accent ? SitaraColors.dusk : SitaraColors.ink)),
            if (note != null) ...[
              SizedBox(width: w * 0.02),
              Text(note, style: SitaraType.body(w * 0.032, color: SitaraColors.muted)),
            ],
          ]),
        );
    return Container(
      width: w,
      height: w / 1.91,
      padding: EdgeInsets.fromLTRB(w * 0.07, w * 0.055, w * 0.07, w * 0.045),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(w * 0.04),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [SitaraColors.paper, Color.lerp(SitaraColors.paper, SitaraColors.dusk, 0.14)!],
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (mine == null) ...[
          // No hour to show (offline, or a preview build): a whole card, never a lone "You ?" (v0.9.7).
          Text('FIND OUR HOUR', style: SitaraType.label(w * 0.03, color: SitaraColors.dusk)),
          SizedBox(height: w * 0.03),
          Text('The hour that suits us both', style: SitaraType.display(w * 0.06, color: SitaraColors.ink)),
          if (askTime) ...[
            SizedBox(height: w * 0.015),
            Text('Needs your birth time', style: SitaraType.body(w * 0.034, color: SitaraColors.muted)),
          ],
        ] else ...[
          Text(mine!.when == 'today' ? 'OUR HOUR TODAY' : 'OUR HOUR TOMORROW',
              style: SitaraType.label(w * 0.03, color: SitaraColors.dusk)),
          row(name.isEmpty ? 'Me' : name, LocalClock.fromIso(mine!.hour.start).format(), accent: true),
          row('You', '?', note: askTime ? 'needs your birth time' : null),
        ],
        const Spacer(),
        Row(children: [
          Image.asset('assets/brand/wordmark.png', height: w * 0.05),
          const Spacer(),
          Text('sitara.today', style: SitaraType.body(w * 0.032, color: SitaraColors.muted)),
        ]),
      ]),
    );
  }
}
