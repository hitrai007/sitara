import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:app_links/app_links.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'content/planets.dart';
import 'core/theme.dart';
import 'data/repository.dart';
import 'features/home/home_screen.dart';
import 'features/onboarding/onboarding_flow.dart';
import 'services/auth.dart';
import 'services/engine.dart';
import 'services/install_source.dart';
import 'services/invites.dart';
import 'services/local_store.dart';
import 'services/push.dart';
import 'state/profile.dart';
import 'services/account_gone.dart';
import 'widgets/launch_mark.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Fonts ship inside the app (assets/google_fonts/, v0.9.7). Before, the first launch downloaded
  // them from Google: text drew in a stand-in font and jumped when the real one arrived, which read
  // as stutter on the first onboarding screens (Hitesh, Galaxy S24 Ultra, 6 Dec 2026). It also
  // means no call to Google's font servers at all.
  GoogleFonts.config.allowRuntimeFetching = false;
  await Glossary.load();
  await LocalStore.load();
  LicenseRegistry.addLicense(() async* {
    for (final f in ['Inter', 'Fraunces']) {
      yield LicenseEntryWithLineBreaks([f], await rootBundle.loadString('assets/google_fonts/OFL-${f.toLowerCase()}.txt'));
    }
    yield const LicenseEntryWithLineBreaks(['GeoNames'],
        'City names, coordinates and time zones from GeoNames (https://www.geonames.org), '
        'licensed under Creative Commons Attribution 4.0 (https://creativecommons.org/licenses/by/4.0/).');
  });
  // An invite is kept until the new user answers it. Sources, first match wins: a sitara.today/i/
  // link that opened the app, then on a first launch the Play install referrer (Android) or a
  // claim of the tap sitara.today noted before sending this iPhone to the App Store (iOS).
  // The same first-launch read also says where the install came from (an invite, our own link, an ad,
  // the store), sent once as the `install` event (services/install_source.dart, v0.9.7).
  final opened = await _watchInviteLinks();
  if (LocalStore.instance.visits <= 1 && LocalStore.instance.installSource == null) {
    String? invite;
    Map<String, Object?> source;
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final answer = await _claim();
      invite = InviteService.fromClaim(answer);
      source = InstallSource.fromClaim(answer);
    } else {
      final r = await InviteService.rawInstallReferrer();
      invite = r != null && r.contains('invite=') ? r : null;
      source = InstallSource.fromReferrer(r);
    }
    if (opened == null && invite != null && LocalStore.instance.pendingInvite == null) {
      LocalStore.instance.pendingInvite = invite;
    }
    LocalStore.instance.installSource = jsonEncode(source);
  }
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: SitaraColors.paper,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));
  runApp(SitaraApp(controller: ProfileController(MockRepository(), auth: await _authService())));
}

/// Invite links that open the app (iOS Universal Links, Android App Links): the one that launched
/// it is stored before the first screen, later ones also wake the home screen. Returns the first.
Future<String?> _watchInviteLinks() async {
  String? first;
  try {
    final links = AppLinks();
    final initial = await links.getInitialLink().timeout(const Duration(seconds: 2), onTimeout: () => null);
    first = initial == null ? null : InviteService.fromLink(initial);
    if (first != null) LocalStore.instance.pendingInvite = first;
    links.uriLinkStream.listen((uri) {
      final r = InviteService.fromLink(uri);
      if (r == null || uri == initial) return; // the stream repeats the launch link
      LocalStore.instance.pendingInvite = r;
      InviteService.linkArrived.value++;
    }, onError: (_) {});
  } catch (_) {}
  return first;
}

/// iPhone first open: screen size in points (smaller side first) and the IANA time zone, the two
/// things sitara.today also noted from the tap. Any failure means no invite, never a delay past 3s.
Future<Object?> _claim() async {
  try {
    final v = PlatformDispatcher.instance.views.first;
    final size = v.physicalSize / v.devicePixelRatio;
    if (size.isEmpty) return null;
    final tz = (await FlutterTimezone.getLocalTimezone().timeout(const Duration(seconds: 1))).identifier;
    final a = size.width.round(), b = size.height.round();
    return await InviteService.claim(sw: min(a, b), sh: max(a, b), tz: tz);
  } catch (_) {
    return null;
  }
}

/// Supabase if configured (flutter run --dart-define-from-file=config/supabase.json), else local.
Future<AuthService> _authService() async {
  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  if (url.isEmpty || key.isEmpty) return LocalAuthService();
  try {
    await Supabase.initialize(url: url, anonKey: key, httpClient: AccountGone());
    final auth = SupabaseAuthService(Supabase.instance.client);
    Engine.init(Supabase.instance.client, auth); // unless --dart-define=SITARA_SYNC=false
    // Daily note: only with the engine on and Firebase configured (config/firebase.json).
    await Push.init(Supabase.instance.client, engineOn: Engine.on);
    unawaited(auth.ensureAnonymousSession()); // never block the first screen on the network
    return auth;
  } catch (_) {
    return LocalAuthService();
  }
}

class SitaraApp extends StatelessWidget {
  const SitaraApp({super.key, required this.controller});
  final ProfileController controller;

  @override
  Widget build(BuildContext context) {
    return ProfileScope(
      controller: controller,
      child: MaterialApp(
        title: 'Sitara',
        debugShowCheckedModeBanner: false,
        theme: buildSitaraTheme(),
        // The launch screen's mark, fading out as the first screen fades in (1.0.0).
        builder: (_, child) => LaunchMark(child: child!),
        // A saved profile opens straight to the day (v0.7.0).
        home: controller.restore() ? const HomeScreen() : const OnboardingFlow(),
      ),
    );
  }
}
