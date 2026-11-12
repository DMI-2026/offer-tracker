import 'package:flutter/material.dart';

abstract final class ColoresApp {
  static const tinta = Color(0xFF102A43);
  static const verde = Color(0xFF13A874);
  static const verdeOscuro = Color(0xFF087A57);
  static const lima = Color(0xFFDDF8A6);
  static const crema = Color(0xFFF5F7F2);
  static const papel = Color(0xFFFFFEFB);
  static const naranja = Color(0xFFFFB65C);
  static const gris = Color(0xFF627D98);
}

ThemeData crearTemaApp() {
  final colores = ColorScheme.fromSeed(
    seedColor: ColoresApp.verde,
    brightness: Brightness.light,
    primary: ColoresApp.verdeOscuro,
    secondary: ColoresApp.naranja,
    surface: ColoresApp.papel,
    onSurface: ColoresApp.tinta,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colores,
    scaffoldBackgroundColor: ColoresApp.crema,
    fontFamily: 'sans-serif',
    textTheme: const TextTheme(
      displaySmall: TextStyle(
        color: ColoresApp.tinta,
        fontSize: 34,
        height: 1.08,
        fontWeight: FontWeight.w800,
        letterSpacing: -1.2,
      ),
      headlineMedium: TextStyle(
        color: ColoresApp.tinta,
        fontSize: 26,
        height: 1.12,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.6,
      ),
      titleLarge: TextStyle(
        color: ColoresApp.tinta,
        fontSize: 20,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.25,
      ),
      bodyLarge: TextStyle(color: ColoresApp.tinta, height: 1.45),
      bodyMedium: TextStyle(color: ColoresApp.gris, height: 1.4),
      labelLarge: TextStyle(fontWeight: FontWeight.w700),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: ColoresApp.crema,
      foregroundColor: ColoresApp.tinta,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: ColoresApp.tinta,
        fontSize: 20,
        fontWeight: FontWeight.w800,
      ),
    ),
    cardTheme: CardThemeData(
      color: ColoresApp.papel,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: ColoresApp.papel,
      height: 72,
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: .08),
      indicatorColor: ColoresApp.lima,
      labelTextStyle: WidgetStateProperty.resolveWith((estados) => TextStyle(
            color: estados.contains(WidgetState.selected)
                ? ColoresApp.tinta
                : ColoresApp.gris,
            fontSize: 11,
            fontWeight: estados.contains(WidgetState.selected)
                ? FontWeight.w800
                : FontWeight.w600,
          )),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: ColoresApp.papel,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFE7ECE6)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: ColoresApp.verde, width: 1.8),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800),
      ),
    ),
  );
}
