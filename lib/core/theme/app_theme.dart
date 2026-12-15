
import 'package:flutter/material.dart';

class AppTheme {
  static const Color primary = Color(0xFF174477);
  static const Color background = Color(0xFFF3F6FA);

  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: primary,
    ),
    fontFamily: 'Roboto',
  );
}
