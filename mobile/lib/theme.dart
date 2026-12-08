import 'package:flutter/material.dart';

// SmartBiz look — indigo + sky-blue on a light page.
class T {
  static const indigo = Color(0xFF4A3FF0);   // primary
  static const sky = Color(0xFF0D99FF);       // accent (chatta)
  static const green = Color(0xFF0F6E56);
  static const red = Color(0xFFB3361A);
  static const bg = Color(0xFFF4F6FA);
  static const card = Colors.white;
  static const line = Color(0xFFE6E8EF);
  static const text = Color(0xFF1E1E2E);
  static const dim = Color(0xFF8A8A9C);
  static const head = Color(0xFFF1F3F8);

  static ThemeData theme() {
    final base = ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: indigo, primary: indigo, surface: bg));
    return base.copyWith(
      scaffoldBackgroundColor: bg,
      appBarTheme: const AppBarTheme(
          backgroundColor: indigo, foregroundColor: Colors.white, elevation: 0, centerTitle: false,
          titleTextStyle: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
      textTheme: base.textTheme.apply(bodyColor: text, displayColor: text),
      cardTheme: CardThemeData(
          color: card, elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14), side: const BorderSide(color: line))),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: line)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: line)),
      ),
    );
  }
}
