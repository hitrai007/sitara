import 'package:flutter/material.dart';

import '../services/analytics.dart';
import 'theme.dart';

/// Where the phone's share sheet opens from (6 Dec 2026 fix). iPad always needed it, and newer
/// iPhones (iOS 26 and later) refuse to open the sheet without it: on Richa's iPhone, Send on a good
/// wish flickered "Getting it ready" and did nothing. Pass it to every share_plus call.
Rect shareOrigin(BuildContext context) {
  final box = context.findRenderObject() as RenderBox?;
  if (box != null && box.hasSize && box.size.width > 0 && box.size.height > 0) {
    return box.localToGlobal(Offset.zero) & box.size;
  }
  final s = MediaQuery.sizeOf(context);
  return Rect.fromCenter(center: Offset(s.width / 2, s.height / 2), width: 1, height: 1);
}

/// When the share sheet can't open: a calm line instead of nothing, and the reason in the device log.
void shareFailed(BuildContext context, Object error, String where) {
  debugPrint('Sitara share ($where): failed ($error)');
  Analytics.error(switch (where) { 'today card' => 'share_card', 'pair card' => 'share_pair', 'invite' => 'share_invite', _ => 'share_wish' }, 'share_failed');
  if (!context.mounted) return;
  ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
    behavior: SnackBarBehavior.floating,
    backgroundColor: SitaraColors.ink,
    content: Text('Your phone\'s share options did not open. Please try again.',
        style: SitaraType.body(14, color: SitaraColors.paper)),
  ));
}
