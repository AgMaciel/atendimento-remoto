import 'package:flutter/material.dart';

final appTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  scaffoldBackgroundColor: const Color(0xFF0D1117),
  colorScheme: const ColorScheme.dark(
    primary: Color(0xFF10B981),
    secondary: Color(0xFF3B82F6),
    surface: Color(0xFF161B22),
    error: Color(0xFFEF4444),
  ),
  textTheme: const TextTheme(
    headlineMedium: TextStyle(fontWeight: FontWeight.w700, letterSpacing: -0.5),
    titleMedium: TextStyle(fontWeight: FontWeight.w600),
  ),
);
