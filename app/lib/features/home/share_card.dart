import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/share_sheet.dart';
import '../../core/theme.dart';
import '../../core/time_format.dart';
import '../../data/models.dart';
import '../../services/analytics.dart';
import '../../services/engine.dart';
import '../../services/invites.dart';
import '../../state/profile.dart';
import '../../widgets/common.dart';
import '../people/friend_screen.dart' show inviterDetails;
import 'home_widgets.dart';

/// The words on the "Share today's card" card (v0.9.6, Hitesh's v0.9.5 review). Written in the
/// first person with clock times, because the person who receives it reads it later and as
/// themselves: "your day is now" read as THEIR day, and "now" was wrong by the time it was opened.
/// Never "your" and never "now".
typedef DayCard = ({String date, String line});

/// Today's card from the phone's copy of today's reading: "My clearest hour today: 9:40 to
/// 10:35am." ("window" when the birth time is not known). Falls back to the day's morning
/// headline when there is no good hour, and to [headline] when there is no reading at all.
DayCard dayCardFor(ProfileController p, String headline) {
  final e = Engine.instance;
  final date = e?.cityToday();
  final j = date == null ? null : e!.readings[date];
  if (j != null) {
    try {
      final r = Reading.fromJson(j);
      final best = r.best;
      if (best != null) {
        final what = p.timeKnown ? 'hour' : 'window';
        return (date: date!, line: 'My clearest $what today: ${formatSpan(best.window.start, best.window.end)}.');
      }
      final before = (j['home'] as Map?)?['headlines']?['before'];
      if (before is String && before.isNotEmpty) return (date: date!, line: before);
    } catch (_) {}
  }
  return (date: date ?? '', line: headline);
}

/// The text that goes with the card (v0.9.6): one line and the person's own invite link, so a
/// friend who likes the card can get Sitara and the two of you are linked.
String dayCardText(String link) => 'Sitara shows the best hour in each day. Find yours: $link';

/// Today's card as a 9:16 image for WhatsApp Status and Stories (v0.7.0, reworded v0.9.6). Cream
/// paper, the date, one big serif line with the times in lavender, a small Sitara mark. Only ever
/// your own day: no scores, never a verdict on a named person.
Future<void> showShareCard(BuildContext context, String headline) {
  final card = dayCardFor(ProfileScope.read(context), headline);
  return showDialog<void>(
    context: context,
    barrierColor: SitaraColors.ink.withValues(alpha: 0.55),
    builder: (_) => _ShareDialog(card: card),
  );
}

class _ShareDialog extends StatefulWidget {
  const _ShareDialog({required this.card});
  final DayCard card;

  @override
  State<_ShareDialog> createState() => _ShareDialogState();
}

class _ShareDialogState extends State<_ShareDialog> {
  final _key = GlobalKey();
  bool _busy = false;

  Future<void> _share() async {
    final p = ProfileScope.read(context);
    setState(() => _busy = true);
    try {
      final box = _key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await box.toImage(pixelRatio: 1080 / box.size.width);
      final bytes = (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
      // A fresh "find our hour" invite for whoever taps the link. Best effort: offline, the link
      // still takes them to the store, it just cannot link the two of you.
      final code = InviteService.newCode();
      try {
        await InviteService.create(code, p.name, inviterDetails(p), story: 'new')
            .timeout(const Duration(seconds: 6));
      } catch (_) {}
      final link = '${InviteService.shareLink(code, p.name)}${p.name.trim().isEmpty ? '?' : '&'}s=d';
      final res = await Share.shareXFiles(
        [XFile.fromData(bytes, mimeType: 'image/png', name: 'sitara-today.png')],
        text: dayCardText(link),
        sharePositionOrigin: mounted ? shareOrigin(context) : null,
      );
      if (res.status != ShareResultStatus.dismissed) Analytics.log('share_card');
    } catch (e) {
      if (mounted) shareFailed(context, e, 'today card');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width * 0.72;
    final date = widget.card.date;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        RepaintBoundary(
          key: _key,
          child: Container(
            width: w,
            height: w * 16 / 9,
            decoration: BoxDecoration(color: SitaraColors.paper, borderRadius: BorderRadius.circular(18)),
            padding: EdgeInsets.fromLTRB(w * 0.1, w * 0.16, w * 0.1, w * 0.1),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // The date, not "TODAY": the card is often seen a day later.
              Text(date.isEmpty ? 'MY DAY' : formatContractDate(date).toUpperCase(),
                  style: SitaraType.label(w * 0.035)),
              SizedBox(height: w * 0.05),
              Text.rich(TextSpan(children: timeSpans(widget.card.line, SitaraType.display(w * 0.1)))),
              const Spacer(),
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Image.asset('assets/brand/wordmark.png', height: w * 0.08),
                const Spacer(),
                Text('sitara.today', style: SitaraType.body(w * 0.038, color: SitaraColors.muted)),
              ]),
            ]),
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: w,
          child: SitaraButton(label: _busy ? 'Getting it ready' : 'Share', dark: true, onPressed: _busy ? null : _share),
        ),
      ]),
    );
  }
}
