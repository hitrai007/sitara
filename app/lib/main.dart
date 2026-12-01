import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'content/planets.dart';
import 'core/theme.dart';
import 'data/repository.dart';
import 'features/onboarding/onboarding_flow.dart';
import 'state/profile.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Glossary.load();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: SitaraColors.paper,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));
  runApp(SitaraApp(controller: ProfileController(MockRepository())));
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
