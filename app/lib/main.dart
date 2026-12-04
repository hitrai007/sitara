import 'dart:async';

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
import 'services/invites.dart';
import 'services/local_store.dart';
import 'services/push.dart';
import 'state/profile.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Glossary.load();
  await LocalStore.load();
  LicenseRegistry.addLicense(() async* {
    yield const LicenseEntryWithLineBreaks(['GeoNames'],
        'City names, coordinates and time zones from GeoNames (https://www.geonames.org), '
        'licensed under Creative Commons Attribution 4.0 (https://creativecommons.org/licenses/by/4.0/).');
  });
  // An invite that came with a Play Store install is kept until the new user answers it.
  if (LocalStore.instance.visits <= 1 && LocalStore.instance.pendingInvite == null) {
    final r = await InviteService.readInstallReferrer();
    if (r != null) LocalStore.instance.pendingInvite = r;
  }
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: SitaraColors.paper,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));
  runApp(SitaraApp(controller: ProfileController(MockRepository(), auth: await _authService())));
}

/// Supabase if configured (flutter run --dart-define-from-file=config/supabase.json), else local.
Future<AuthService> _authService() async {
  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  if (url.isEmpty || key.isEmpty) return LocalAuthService();
  try {
    await Supabase.initialize(url: url, anonKey: key);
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
        // A saved profile opens straight to the day (v0.7.0).
        home: controller.restore() ? const HomeScreen() : const OnboardingFlow(),
      ),
    );
  }
}
