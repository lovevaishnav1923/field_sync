import 'package:flutter/material.dart';

const teal = Color(0xFF006D60);
const ink = Color(0xFF142D2A);
const muted = Color(0xFF536764);
const border = Color(0xFFDDE6E3);
const canvas = Color(0xFFF5F8F7);

final appTheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    seedColor: teal,
    primary: teal,
    surface: Colors.white,
    onSurface: ink,
    onSurfaceVariant: muted,
    outlineVariant: border,
  ),
  scaffoldBackgroundColor: canvas,
  appBarTheme: const AppBarTheme(
    backgroundColor: canvas,
    foregroundColor: ink,
    centerTitle: false,
    scrolledUnderElevation: 0,
    titleTextStyle: TextStyle(
      fontSize: 21,
      fontWeight: FontWeight.w700,
      color: ink,
      letterSpacing: -0.5,
    ),
  ),
  floatingActionButtonTheme: const FloatingActionButtonThemeData(
    backgroundColor: teal,
    foregroundColor: Colors.white,
    elevation: 3,
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    hintStyle: const TextStyle(color: muted),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFB7C9C5)),
    ),
  ),
);
