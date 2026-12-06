import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'analytics.dart';

/// The minimum app version (error plan decision 3, Hitesh 6 Dec 2026). The server keeps the lowest
/// version it still serves in `app_config` (supabase/0010_errors.sql: min_version_android,
/// min_version_ios). When this build is older, Home shows "A new version of Sitara is ready" with
/// Update, and the reading already on the phone stays readable underneath.
///
/// Raise a minimum only after the new build is live in the store, and only when an old build would
/// break (for example a server answer it cannot read). Offline or unset, nothing is shown.
class VersionGate {
  static final blocked = ValueNotifier<bool>(false);
  static bool _checked = false;

  /// Where Update goes: sitara.today/get sends Android to Play and iPhone to the App Store.
  static const updateUrl = 'https://sitara.today/get?s=update';

  /// Once per app start. Best effort: any failure leaves the app as it is.
  static Future<void> check() async {
    if (_checked) return;
    _checked = true;
    try {
      final key = Platform.isIOS ? 'min_version_ios' : 'min_version_android';
      final row = await Supabase.instance.client
          .from('app_config')
          .select('value')
          .eq('key', key)
          .maybeSingle()
          .timeout(const Duration(seconds: 6));
      final min = row?['value'] as String?;
      if (min != null && isOlder(kAppVersion, min)) {
        blocked.value = true;
        Analytics.error('version', 'version_blocked');
      }
    } catch (e) {
      debugPrint('Sitara version check: skipped ($e)');
    }
  }

  /// True when version `a` ("0.9.6") is lower than `b`. Anything unreadable counts as not older.
  @visibleForTesting
  static bool isOlder(String a, String b) {
    List<int>? parts(String v) {
      final p = v.trim().split('.').map(int.tryParse).toList();
      if (p.length != 3 || p.contains(null)) return null;
      return p.cast<int>();
    }

    final x = parts(a), y = parts(b);
    if (x == null || y == null) return false;
    for (var i = 0; i < 3; i++) {
      if (x[i] != y[i]) return x[i] < y[i];
    }
    return false;
  }
}
