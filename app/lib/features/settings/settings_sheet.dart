import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../data/cities.dart' show citiesCredit;
import '../../state/profile.dart';
import '../../services/local_store.dart';
import '../../services/invites.dart';
import '../people/invite_consent.dart';
import 'delete_data.dart';
import 'note_time_sheet.dart';
import '../../services/push.dart';
import 'package:app_settings/app_settings.dart';

/// A small settings sheet from the top bar: protect your readings (P4), sound (D32).
Future<void> showSettingsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: SitaraColors.paper,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    isScrollControlled: true, // tall enough for every row; scrolls on small phones
    builder: (_) => const _SettingsSheet(),
  );
}

class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet();

  @override
  Widget build(BuildContext context) {
    final p = ProfileScope.of(context);
    return SafeArea(
      child: SingleChildScrollView(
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
            // Google sign-in is phase 2, with payments (Hitesh, 5 Dec 2026): the row is hidden.
            if (kGoogleSignIn) ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: const Icon(Icons.shield_outlined, color: SitaraColors.inkSoft),
              title: Text('Protect this if you change phones',
                  style: SitaraType.body(16, color: SitaraColors.ink, weight: FontWeight.w500)),
              subtitle: Text(p.auth.isLinked ? 'Signed in as ${p.auth.linkedEmail}' : 'Sign in with Google',
                  style: SitaraType.body(13, color: SitaraColors.muted)),
              onTap: p.auth.isLinked ? null : () => linkGoogleAccount(context),
            ),
            // Coming soon moved back to the reading in v0.7.0, so it is not repeated here.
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
            // Credits for open data and packages; GeoNames asks for attribution (CC BY 4.0).
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: const Icon(Icons.info_outline_rounded, color: SitaraColors.inkSoft),
              title: Text('Licences', style: SitaraType.body(16, color: SitaraColors.ink, weight: FontWeight.w500)),
              subtitle: Text(citiesCredit, style: SitaraType.body(13, color: SitaraColors.muted)),
              onTap: () => showLicensePage(context: context, applicationName: 'Sitara'),
            ),
            // Last, under its own label, so nobody taps it while changing the sound (D83, 4 Dec 2026).
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 18, 4, 2),
              child: Text('YOUR DATA', style: SitaraType.label(11, color: SitaraColors.muted)),
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: const Icon(Icons.delete_outline_rounded, color: SitaraColors.inkSoft),
              title: Text('Delete my data', style: SitaraType.body(16, color: SitaraColors.ink, weight: FontWeight.w500)),
              subtitle: Text('Your birth details and account, from this phone and our servers',
                  style: SitaraType.body(13, color: SitaraColors.muted)),
              onTap: () {
                final root = Navigator.of(context).context;
                Navigator.of(context).pop();
                showDeleteDataSheet(root);
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Links Google to the anonymous account. Until Supabase is set up the stub returns false.
/// Google sign-in rows and prompts stay hidden until phase 2 (payments). Flip to show them again.
const kGoogleSignIn = false;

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

/// Daily note (4 Dec 2026, mockup design/mockups/daily-note.html, section 2b). Four states: off
/// (tap to say yes), on (shows the time and city), paused, and blocked by the phone ("Turn on"
/// opens the phone's own notification settings for Sitara). Builds without the daily note keep the
/// old honest line, "starts once notes switch on".
class _DailyNoteRow extends StatefulWidget {
  @override
  State<_DailyNoteRow> createState() => _DailyNoteRowState();
}

class _DailyNoteRowState extends State<_DailyNoteRow> {
  @override
  Widget build(BuildContext context) {
    final push = Push.instance;
    if (push == null) return _row(context, null);
    return ValueListenableBuilder<int>(valueListenable: push.changes, builder: (context, _, __) => _row(context, push));
  }

  Widget _row(BuildContext context, Push? push) {
    final p = ProfileScope.read(context);
    final m = LocalStore.instance.dailyNoteMinutes;
    final time = noteTimeLabel(m);
    final city = p.currentPlace?.name;
    final state = push?.state;
    final subtitle = switch (state) {
      null => 'A short note about your day, each day at $time. Tap to change the time.',
      NoteState.off => 'Off',
      NoteState.on => city == null ? time : '$time, $city time',
      NoteState.paused => 'Paused',
      NoteState.blocked => "Off in your phone's settings",
    };
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: Icon(state == NoteState.blocked ? Icons.notifications_off_outlined : Icons.notifications_none_rounded,
          color: SitaraColors.inkSoft),
      // Builds without Firebase keep the plain "Coming soon" row (Hitesh, 5 Dec 2026); builds with it
      // show the real state.
      title: push == null
          ? Row(children: [
              Text('Daily note', style: SitaraType.body(16, color: SitaraColors.ink, weight: FontWeight.w500)),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: SitaraColors.dusk.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text('COMING SOON', style: SitaraType.label(10, color: SitaraColors.dusk)),
              ),
            ])
          : Text('Daily note', style: SitaraType.body(16, color: SitaraColors.ink, weight: FontWeight.w500)),
      subtitle: Text(subtitle, style: SitaraType.body(13, color: SitaraColors.muted)),
      trailing: state == NoteState.blocked
          ? Text('Turn on', style: SitaraType.body(13.5, color: SitaraColors.dusk, weight: FontWeight.w600))
          : null,
      onTap: () async {
        if (state == NoteState.blocked) {
          await AppSettings.openAppSettings(type: AppSettingsType.notification);
          return;
        }
        if (state == NoteState.off) {
          // Tapping the row is an explicit yes, so the phone's prompt may follow straight away.
          final ok = await push!.enable();
          if (!ok || !context.mounted) return;
        }
        if (context.mounted) await showNoteTimeSheet(context);
        if (mounted) setState(() {});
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
  // Close Settings first so the consent sheet and its confirmation sit on the reading, not behind.
  final nav = Navigator.of(context);
  final root = nav.context;
  nav.pop();
  await showInviteConsent(root, inv.code, inv.from);
}
