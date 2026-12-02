import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'content/planets.dart';
import 'core/theme.dart';
import 'data/repository.dart';
import 'features/onboarding/onboarding_flow.dart';
import 'services/auth.dart';
import 'services/local_store.dart';
import 'state/profile.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Glossary.load();
  await LocalStore.load();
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
        home: const OnboardingFlow(),
      ),
    );
  }
}
