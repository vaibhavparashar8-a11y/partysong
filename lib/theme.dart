import 'package:material_ui/material_ui.dart';

/// Dark party theme with neon accents.
class Neon {
  static const bg = Color(0xFF0B0614);
  static const surface = Color(0xFF160D26);
  static const surfaceHigh = Color(0xFF221438);
  static const pink = Color(0xFFFF2E97);
  static const cyan = Color(0xFF00F0FF);
  static const purple = Color(0xFFB14CFF);
  static const lime = Color(0xFFB6FF3B);
  static const yellow = Color(0xFFFFE14D);

  static const gradient = LinearGradient(
    colors: [pink, purple, cyan],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static List<BoxShadow> glow(Color c, {double blur = 18}) => [
    BoxShadow(color: c.withValues(alpha: 0.55), blurRadius: blur),
  ];
}

ThemeData buildPartyTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: Neon.pink,
        brightness: Brightness.dark,
      ).copyWith(
        primary: Neon.pink,
        secondary: Neon.cyan,
        tertiary: Neon.lime,
        surface: Neon.surface,
        surfaceContainerHighest: Neon.surfaceHigh,
        onPrimary: Colors.white,
        onSecondary: Colors.black,
      );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Neon.bg,
    appBarTheme: const AppBarTheme(
      backgroundColor: Neon.bg,
      centerTitle: false,
      elevation: 0,
      titleTextStyle: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.5,
        color: Colors.white,
      ),
    ),
    cardTheme: CardThemeData(
      color: Neon.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: Neon.purple.withValues(alpha: 0.35)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Neon.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Neon.purple.withValues(alpha: 0.4)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Neon.cyan, width: 2),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Neon.surface,
      selectedColor: Neon.pink.withValues(alpha: 0.85),
      side: BorderSide(color: Neon.purple.withValues(alpha: 0.5)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: Neon.pink,
      foregroundColor: Colors.white,
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: Neon.cyan,
      thumbColor: Neon.pink,
      inactiveTrackColor: Neon.surfaceHigh,
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
