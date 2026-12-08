import 'package:flutter/material.dart';

class AppTheme {
  /// Biru tua utama aplikasi.
  static const primary = Color(0xFF14337A);
  static const navyDark = Color(0xFF050B24);
  static const navyLight = Color(0xFF2557C7);
  static const surface = Color(0xFFF3F5FA);

  /// Gradasi biru tua untuk splash, header, dan tombol.
  static const gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [navyDark, primary, navyLight],
    stops: [0.0, 0.6, 1.0],
  );

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isLight = brightness == Brightness.light;
    var scheme = ColorScheme.fromSeed(seedColor: primary, brightness: brightness);
    if (isLight) {
      scheme = scheme.copyWith(primary: primary, onPrimary: Colors.white);
    }
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c, width: w),
        );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: isLight ? surface : null,
      appBarTheme: const AppBarTheme(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isLight ? Colors.white : scheme.surface,
        border: border(Colors.transparent),
        enabledBorder: border(scheme.outlineVariant.withOpacity(0.5)),
        focusedBorder: border(scheme.primary, 1.6),
        errorBorder: border(scheme.error),
        focusedErrorBorder: border(scheme.error, 1.6),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      ),
    );
  }
}
