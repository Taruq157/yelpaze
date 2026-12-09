import 'package:flutter/material.dart';

/// Retro-pop palet: krem kağıt, mürekkep laciverti, domates, hardal, turkuaz, şeker pembesi.
abstract final class Palette {
  static const cream = Color(0xFFFFF4E0);
  static const paper = Color(0xFFFFE9C2);
  static const ink = Color(0xFF1E1B3A);
  static const tomato = Color(0xFFFF5A36);
  static const mustard = Color(0xFFFFC93C);
  static const teal = Color(0xFF1FB5A8);
  static const pink = Color(0xFFFF6FB5);
  static const violet = Color(0xFF6C4CF1);
  static const sky = Color(0xFF4DA8FF);
  static const needle = Color(0xFFE8253A);
  static const night = Color(0xFF17142B);
  static const nightSurface = Color(0xFF241F45);
  static const nightRaised = Color(0xFF312A5C);
}

class YTheme {
  final bool dark;
  final Color bg, surface, raised, text, textMuted, border;
  final Color primary, onPrimary, secondary, onSecondary, accent;
  final Color teamA, teamB;
  final Color dialFace, dialRim, curtain, curtainStripe, needle;
  final Color slice2, slice3, slice4, sliceText, shadow;

  const YTheme({
    required this.dark,
    required this.bg,
    required this.surface,
    required this.raised,
    required this.text,
    required this.textMuted,
    required this.border,
    required this.primary,
    required this.onPrimary,
    required this.secondary,
    required this.onSecondary,
    required this.accent,
    required this.teamA,
    required this.teamB,
    required this.dialFace,
    required this.dialRim,
    required this.curtain,
    required this.curtainStripe,
    required this.needle,
    required this.slice2,
    required this.slice3,
    required this.slice4,
    required this.sliceText,
    required this.shadow,
  });

  static const light = YTheme(
    dark: false,
    bg: Palette.cream,
    surface: Colors.white,
    raised: Palette.paper,
    text: Palette.ink,
    textMuted: Color(0xFF6B6688),
    border: Palette.ink,
    primary: Palette.tomato,
    onPrimary: Colors.white,
    secondary: Palette.mustard,
    onSecondary: Palette.ink,
    accent: Palette.teal,
    teamA: Palette.violet,
    teamB: Palette.teal,
    dialFace: Colors.white,
    dialRim: Palette.ink,
    curtain: Palette.sky,
    curtainStripe: Color(0xFF3B8EE0),
    needle: Palette.needle,
    slice2: Palette.mustard,
    slice3: Palette.tomato,
    slice4: Palette.violet,
    sliceText: Colors.white,
    shadow: Palette.ink,
  );

  static const darkTheme = YTheme(
    dark: true,
    bg: Palette.night,
    surface: Palette.nightSurface,
    raised: Palette.nightRaised,
    text: Palette.cream,
    textMuted: Color(0xFFA9A3CC),
    border: Color(0xFF0B0918),
    primary: Palette.tomato,
    onPrimary: Colors.white,
    secondary: Palette.mustard,
    onSecondary: Palette.ink,
    accent: Palette.teal,
    teamA: Color(0xFF9A82FF),
    teamB: Palette.teal,
    dialFace: Palette.cream,
    dialRim: Color(0xFF0B0918),
    curtain: Palette.violet,
    curtainStripe: Color(0xFF5A3BDB),
    needle: Palette.needle,
    slice2: Palette.mustard,
    slice3: Palette.tomato,
    slice4: Palette.teal,
    sliceText: Colors.white,
    shadow: Colors.black,
  );

  Color teamColor(bool isA) => isA ? teamA : teamB;

  ThemeData toMaterial() => ThemeData(
        brightness: dark ? Brightness.dark : Brightness.light,
        scaffoldBackgroundColor: bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primary,
          brightness: dark ? Brightness.dark : Brightness.light,
          primary: primary,
          surface: surface,
        ),
        textSelectionTheme: TextSelectionThemeData(cursorColor: primary),
        pageTransitionsTheme: const PageTransitionsTheme(builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        }),
      );
}

/// Kalın, sıkı başlık stili.
TextStyle display(double size, Color color) =>
    TextStyle(fontSize: size, fontWeight: FontWeight.w900, letterSpacing: -0.5, color: color, height: 1.1);
