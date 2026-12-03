import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../state/profile.dart';
import '../home/home_widgets.dart' show showFakeDoorSheet;
import '../../core/time_format.dart';
import '../../services/local_store.dart';
import '../../services/invites.dart';
import '../people/invite_consent.dart';

/// A small settings sheet from the top bar: protect your readings (P4), sound (D32).
Future<void> showSettingsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: SitaraColors.paper,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => const _SettingsSheet(),
  );
}

class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet();

  @override
  Widget build(BuildContext context) {
    final p = ProfileScope.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Long-press the title to reset hints (testing aid, v0.6.0).
            GestureDetector(
              onLongPress: () async {
                HapticFeedback.mediumImpact();
                await LocalStore.instance.resetHints();
                p.update((p) => p.notifyAskedThisSession = false);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: SitaraColors.ink,
                    content: Text('Hints reset. The next visit counts as a return.',
                        style: SitaraType.body(14, color: SitaraColors.paper)),
                  ));
                }
              },
              child: Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text('Settings', style: SitaraType.display(24)),
              ),
            ),
            _DailyNoteRow(),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: const Icon(Icons.shield_outlined, color: SitaraColors.inkSoft),
              title: Text('Protect this if you change phones',
                  style: SitaraType.body(16, color: SitaraColors.ink, weight: FontWeight.w500)),
              subtitle: Text(p.auth.isLinked ? 'Signed in as ${p.auth.linkedEmail}' : 'Sign in with Google',
                  style: SitaraType.body(13, color: SitaraColors.muted)),
              onTap: p.auth.isLinked ? null : () => linkGoogleAccount(context),
            ),
            // Coming soon lives here now, off the reading (v0.5.0).
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: const Icon(Icons.event_outlined, color: SitaraColors.inkSoft),
              title: Text('When should you do the big thing?',
                  style: SitaraType.body(16, color: SitaraColors.ink, weight: FontWeight.w500)),
              subtitle: Text('Coming soon', style: SitaraType.body(13, color: SitaraColors.muted)),
              onTap: () => showFakeDoorSheet(context, id: 'muhurat', title: 'When should you do the big thing?'),
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: const Icon(Icons.favorite_border_rounded, color: SitaraColors.inkSoft),
              title: Text('What will you two be like on an ordinary Tuesday?',
                  style: SitaraType.body(16, color: SitaraColors.ink, weight: FontWeight.w500)),
              subtitle: Text('Coming soon', style: SitaraType.body(13, color: SitaraColors.muted)),
              onTap: () => showFakeDoorSheet(context,
                  id: 'compatibility', title: 'What will you two be like on an ordinary Tuesday?'),
            ),
            // For links opened outside the Play Store (side-loaded test builds), paste the message.
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: const Icon(Icons.link_rounded, color: SitaraColors.inkSoft),
              title: Text('Got an invite link?', style: SitaraType.body(16, color: SitaraColors.ink, weight: FontWeight.w500)),
              subtitle: Text('Paste the message a friend sent you', style: SitaraType.body(13, color: SitaraColors.muted)),
              onTap: () => _pasteInvite(context),
            ),
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              secondary: const Icon(Icons.volume_up_outlined, color: SitaraColors.inkSoft),
              title: Text('Sound', style: SitaraType.body(16, color: SitaraColors.ink, weight: FontWeight.w500)),
              value: p.soundOn,
              activeThumbColor: SitaraColors.dusk,
              onChanged: (v) {
                HapticFeedback.selectionClick();
                p.update((p) => p.soundOn = v);
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Links Google to the anonymous account. Until Supabase is set up the stub returns false.
Future<void> linkGoogleAccount(BuildContext context) async {
  final p = ProfileScope.read(context);
  final ok = await p.auth.linkGoogle();
  if (!context.mounted) return;
  p.update((_) {});
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    behavior: SnackBarBehavior.floating,
    backgroundColor: SitaraColors.ink,
    content: Text(
      ok ? 'Signed in. Your readings are protected.' : 'Google sign-in arrives in a coming build.',
      style: SitaraType.body(14, color: SitaraColors.paper),
    ),
  ));
}

/// Daily note time (default 7am). Stored only for now: notifications are not switched on yet.
class _DailyNoteRow extends StatefulWidget {
  @override
  State<_DailyNoteRow> createState() => _DailyNoteRowState();
}

class _DailyNoteRowState extends State<_DailyNoteRow> {
  int get _m => LocalStore.instance.dailyNoteMinutes;

  @override
  Widget build(BuildContext context) {
    final label = LocalClock(_m ~/ 60, _m % 60).format();
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: const Icon(Icons.notifications_none_rounded, color: SitaraColors.inkSoft),
      title: Text('Daily note', style: SitaraType.body(16, color: SitaraColors.ink, weight: FontWeight.w500)),
      subtitle: Text('$label  \u00B7  starts once notes switch on',
          style: SitaraType.body(13, color: SitaraColors.muted)),
      onTap: () async {
        final t = await showTimePicker(
          context: context,
          initialTime: TimeOfDay(hour: _m ~/ 60, minute: _m % 60),
          helpText: 'Daily note time',
        );
        if (t != null) setState(() => LocalStore.instance.dailyNoteMinutes = t.hour * 60 + t.minute);
      },
    );
  }
}

Future<void> _pasteInvite(BuildContext context) async {
  final c = TextEditingController();
  final text = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: SitaraColors.paper,
      title: Text('Paste the invite', style: SitaraType.display(22)),
      content: TextField(controller: c, maxLines: 4, decoration: const InputDecoration(hintText: 'The whole message is fine')),
      actions: [
        TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.of(ctx).pop(c.text), child: const Text('Open')),
      ],
    ),
  );
  if (text == null || !context.mounted) return;
  final inv = InviteService.parse(text);
  if (inv == null) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: SitaraColors.ink,
      content: Text("That doesn't look like a Sitara invite.", style: SitaraType.body(14, color: SitaraColors.paper)),
    ));
    return;
  }
  await showInviteConsent(context, inv.code, inv.from);
}
