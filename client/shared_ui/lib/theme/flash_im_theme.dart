import 'package:flutter/material.dart';

ThemeData buildFlashImDarkTheme() {
  final baseScheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFFF6C15A),
    brightness: Brightness.dark,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: baseScheme.copyWith(
      primary: const Color(0xFFF6C15A),
      surface: const Color(0xFF08111F),
    ),
    scaffoldBackgroundColor: const Color(0xFF040912),
  );
}
