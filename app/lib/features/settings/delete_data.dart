import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../services/engine.dart';
import '../../services/person_days.dart';
import '../../services/push.dart';
import '../../services/local_store.dart';
import '../../state/profile.dart';
import '../../widgets/common.dart';
import '../onboarding/onboarding_flow.dart';

/// "Delete my data" (approved by Hitesh 4 Dec 2026, mockup https://claude.ai/artifact/GFGK26k3ghZdifxYs93jhF).
/// One calm sheet that lists exactly what goes, one ink button, no red, no typing "DELETE".
/// The server side goes first (account, invites, friend links, stored birth details); only when
/// that worked is the phone cleared, so a failed delete never leaves half the data behind.
Future<void> showDeleteDataSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: SitaraColors.paper,
    showDragHandle: true,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => const _DeleteSheet(),
  );
}

class _DeleteSheet extends StatefulWidget {
  const _DeleteSheet();

  @override
  State<_DeleteSheet> createState() => _DeleteSheetState();
}

class _DeleteSheetState extends State<_DeleteSheet> {
  bool _busy = false;
  bool _failed = false;

  Future<void> _delete() async {
    HapticFeedback.mediumImpact();
    setState(() {
      _busy = true;
      _failed = false;
    });
    final p = ProfileScope.read(context);
    final ok = await p.auth.deleteAccount();
    if (!mounted) return;
    if (!ok) {
      setState(() {
        _busy = false;
        _failed = true;
      });
      return;
    }
    await LocalStore.instance.clearAll();
    Engine.instance?.clear();
    PersonDays.clear();
    await Push.instance?.forget(); // the server row went with the account (0007, on delete cascade)
    p.reset();
    if (!mounted) return;
    final nav = Navigator.of(context, rootNavigator: true);
    final messenger = ScaffoldMessenger.of(context);
    nav.pushAndRemoveUntil(MaterialPageRoute<void>(builder: (_) => const OnboardingFlow()), (_) => false);
    messenger.showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: SitaraColors.ink,
      content: Text('Your data is deleted. Sitara starts fresh.', style: SitaraType.body(14, color: SitaraColors.paper)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    Widget item(String t) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 5,
              height: 5,
              margin: const EdgeInsets.only(top: 9, right: 12),
              decoration: const BoxDecoration(color: SitaraColors.dusk, shape: BoxShape.circle),
            ),
            Expanded(child: Text(t, style: SitaraType.body(15, color: SitaraColors.ink))),
          ]),
        );
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 0, 28, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Delete your data?', style: SitaraType.display(26)),
          const SizedBox(height: 10),
          Text('This removes from Sitara, for good:', style: SitaraType.body(15, color: SitaraColors.inkSoft)),
          const SizedBox(height: 12),
          item('Your birth details and your account'),
          item('The people you added, and your links with friends who joined'),
          item('Your check-ins and the questions you asked'),
          const SizedBox(height: 6),
          Text('Friends who joined you keep their own Sitara. You can start again any time.',
              style: SitaraType.body(14.5, color: SitaraColors.inkSoft, height: 1.5)),
          if (_failed) ...[
            const SizedBox(height: 14),
            Text("Couldn't reach Sitara just now. Nothing was deleted. Try again in a bit.",
                style: SitaraType.body(14, color: SitaraColors.dusk, height: 1.45)),
          ],
          const SizedBox(height: 22),
          SitaraButton(
            label: _busy ? 'Deleting' : 'Delete my data',
            onPressed: _busy ? null : _delete,
          ),
          const SizedBox(height: 4),
          Center(
            child: TextButton(
              onPressed: _busy ? null : () => Navigator.of(context).pop(),
              style: TextButton.styleFrom(foregroundColor: SitaraColors.ink),
              child: Text('Keep it', style: SitaraType.body(15, color: SitaraColors.ink, weight: FontWeight.w600)),
            ),
          ),
        ]),
      ),
    );
  }
}
