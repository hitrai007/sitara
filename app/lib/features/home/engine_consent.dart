import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../services/engine.dart';
import '../../services/local_store.dart';
import '../../state/profile.dart';
import '../../widgets/common.dart';

/// For someone who set up Sitara on an older build, where birth details stayed on the phone.
/// Before their details go to their private account (D83) they see the same consent line new users
/// see on the intro, once. "Not now" keeps the preview day; they are asked again on a later open.
Future<void> showEngineConsent(BuildContext context) async {
  final yes = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: SitaraColors.paper,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 0, 28, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Your day, from your own chart', style: SitaraType.display(26)),
          const SizedBox(height: 12),
          Text(
              'By continuing, you agree that your birth details are kept in your private account so '
              'Sitara can write your day. Delete them any time in Settings.',
              style: SitaraType.body(15, color: SitaraColors.inkSoft, height: 1.5)),
          const SizedBox(height: 24),
          SitaraButton(label: 'Continue', onPressed: () => Navigator.of(ctx).pop(true)),
          const SizedBox(height: 4),
          Center(
            child: TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              style: TextButton.styleFrom(foregroundColor: SitaraColors.ink),
              child: Text('Not now', style: SitaraType.body(15, color: SitaraColors.ink, weight: FontWeight.w600)),
            ),
          ),
        ]),
      ),
    ),
  );
  if (yes != true || !context.mounted) return;
  LocalStore.instance.consentAt = DateTime.now().toUtc().toIso8601String();
  Engine.instance?.clear();
  ProfileScope.read(context).update((p) {
    p.personaId = Engine.me;
    p.mockDate = null;
  });
}
