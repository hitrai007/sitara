import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Sitara's palette. Soft, minimal, warm. Type carries the product (D14).
class SitaraColors {
  static const paper = Color(0xFFF6F2EC); // warm off-white background
  static const paperDeep = Color(0xFFEDE7DE); // cards, dividers
  static const ink = Color(0xFF1F1D2B); // primary text
  static const inkSoft = Color(0xFF4A4658); // body text
  static const muted = Color(0xFF8A8597); // captions
  static const dusk = Color(0xFF7B6FAE); // accent, used sparingly
  static const gold = Color(0xFFC6A664); // stars and the done state
  static const night = Color(0xFF15142A); // reveal screen
  static const nightSoft = Color(0xFF24223F);

  // Band colours: quiet tints, never alarming.
  static const strong = Color(0xFF6E9A7E);
  static const good = Color(0xFF8DAE8F);
  static const steady = Color(0xFFB7AE9E);
  static const careful = Color(0xFFC9A27A);
  static const rough = Color(0xFFB98A86);
}

class SitaraType {
  /// Display serif for headlines and reveals.
  static TextStyle display(double size, {Color color = SitaraColors.ink, FontWeight weight = FontWeight.w400}) =>
      GoogleFonts.fraunces(fontSize: size, height: 1.18, color: color, fontWeight: weight, letterSpacing: -0.3);

  /// Body sans for reading text and UI.
  static TextStyle body(double size,
          {Color color = SitaraColors.inkSoft, FontWeight weight = FontWeight.w400, double height = 1.55}) =>
      GoogleFonts.inter(fontSize: size, height: height, color: color, fontWeight: weight);

  static TextStyle label(double size, {Color color = SitaraColors.muted}) =>
      GoogleFonts.inter(fontSize: size, color: color, fontWeight: FontWeight.w500, letterSpacing: 1.2);
}

ThemeData buildSitaraTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: SitaraColors.dusk,
      surface: SitaraColors.paper,
      brightness: Brightness.light,
    ),
    scaffoldBackgroundColor: SitaraColors.paper,
    splashFactory: InkSparkle.splashFactory,
  );
  return base.copyWith(
    textTheme: GoogleFonts.interTextTheme(base.textTheme).apply(
      bodyColor: SitaraColors.inkSoft,
      displayColor: SitaraColors.ink,
    ),
    textSelectionTheme: const TextSelectionThemeData(cursorColor: SitaraColors.dusk),
  );
}

/// A soft crossfade with a few pixels of rise. Used for every route change.
Route<T> calmRoute<T>(Widget page, {Duration duration = SitaraMotion.slow}) => PageRouteBuilder<T>(
      transitionDuration: duration,
      reverseTransitionDuration: SitaraMotion.calm,
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, animation, __, child) {
        final curved = CurvedAnimation(parent: animation, curve: SitaraMotion.ease);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, 0.02), end: Offset.zero).animate(curved),
            child: child,
          ),
        );
      },
    );

/// Motion constants. Slow and soft; nothing snaps.
class SitaraMotion {
  static const quick = Duration(milliseconds: 280);
  static const calm = Duration(milliseconds: 520);
  static const slow = Duration(milliseconds: 900);
  static const ease = Curves.easeOutCubic;

  // Coming back to Today (1.0.0, docs/HANDBOOK.md 8.3 "How Today arrives").
  static const arrive = Duration(milliseconds: 400); // launch mark out, whole reading in
  static const glide = Duration(milliseconds: 500); // the day's dot, from where you last saw it
  static const glideWait = Duration(milliseconds: 300); // lets the phone's own opening animation finish
  static const reduced = Duration(milliseconds: 150); // the only fade with Reduce Motion
  static const greetingBeat = Duration(milliseconds: 300); // greeting first (1.0.2): the reading follows
}

/// The phone asks for less motion: Android's Remove animations, or iPhone's Reduce Motion. Flutter
/// reports the two separately, so checking only `disableAnimations` misses every iPhone.
bool lessMotion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) || MediaQuery.of(context).reduceMotion;
