import 'package:flutter/material.dart';

abstract final class ColoresApp {
  static const tinta = Color(0xFF102A43);
  static const verde = Color(0xFF13A874);
  static const verdeOscuro = Color(0xFF087A57);
  static const lima = Color(0xFFDDF8A6);
  static const crema = Color(0xFFF5F7F2);
  static const papel = Color(0xFFFFFEFB);
  static const naranja = Color(0xFFFFB65C);
  static const gris = Color(0xFF52697F);
}

ThemeData crearTemaApp({Brightness brightness = Brightness.light}) {
  final oscuro = brightness == Brightness.dark;
  final colores = ColorScheme.fromSeed(
    seedColor: ColoresApp.verde,
    brightness: brightness,
    primary: oscuro ? ColoresApp.verde : ColoresApp.verdeOscuro,
    // En oscuro, el onPrimary de la semilla queda en 4.3:1 sobre el verde;
    // el fondo oscuro de la app da 5.8:1 (AA, #53).
    onPrimary: oscuro ? const Color(0xFF0F1A23) : Colors.white,
    secondary: ColoresApp.naranja,
    surface: oscuro ? const Color(0xFF14212B) : ColoresApp.papel,
    onSurface: oscuro ? Colors.white : ColoresApp.tinta,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colores,
    scaffoldBackgroundColor:
        oscuro ? const Color(0xFF0F1A23) : ColoresApp.crema,
    fontFamily: 'sans-serif',
    textTheme: TextTheme(
      displaySmall: TextStyle(
        color: colores.onSurface,
        fontSize: 34,
        height: 1.08,
        fontWeight: FontWeight.w800,
        letterSpacing: -1.2,
      ),
      headlineMedium: TextStyle(
        color: colores.onSurface,
        fontSize: 26,
        height: 1.12,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.6,
      ),
      titleLarge: TextStyle(
        color: colores.onSurface,
        fontSize: 20,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.25,
      ),
      bodyLarge: TextStyle(color: colores.onSurface, height: 1.45),
      bodyMedium: TextStyle(
        color: oscuro ? const Color(0xFFB8C6D1) : ColoresApp.gris,
        height: 1.4,
      ),
      labelLarge: const TextStyle(fontWeight: FontWeight.w700),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: oscuro ? const Color(0xFF0F1A23) : ColoresApp.crema,
      foregroundColor: colores.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: colores.onSurface,
        fontSize: 20,
        fontWeight: FontWeight.w800,
      ),
    ),
    cardTheme: CardThemeData(
      color: colores.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colores.surface,
      height: 72,
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: .08),
      indicatorColor: ColoresApp.lima,
      iconTheme: WidgetStateProperty.resolveWith(
        (estados) => IconThemeData(
          color: estados.contains(WidgetState.selected)
              ? ColoresApp.tinta
              : oscuro
                  ? const Color(0xFFB8C6D1)
                  : ColoresApp.gris,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (estados) => TextStyle(
          color: estados.contains(WidgetState.selected)
              ? colores.onSurface
              : oscuro
                  ? const Color(0xFFB8C6D1)
                  : ColoresApp.gris,
          fontSize: 11,
          fontWeight: estados.contains(WidgetState.selected)
              ? FontWeight.w800
              : FontWeight.w600,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: oscuro ? const Color(0xFF1B2C3A) : ColoresApp.papel,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(
          color: oscuro ? const Color(0xFF2B4154) : const Color(0xFFE7ECE6),
        ),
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
