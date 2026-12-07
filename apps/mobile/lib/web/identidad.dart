// Identidad visual de Cazaofertas, portada 1:1 desde apps/web/css/base.css.
// Los nombres siguen los tokens del CSS para que cualquiera pueda comparar.

import 'package:flutter/material.dart';

abstract final class Caza {
  // Paleta
  static const tinta = Color(0xFF1C1B18);
  static const ciruela = Color(0xFF1C1B18);
  static const muted = Color(0xFF8B877C);
  static const amarillo = Color(0xFFFFD84D);
  static const amarilloHondo = Color(0xFFE9BF2E);
  static const papel = Color(0xFFFBFAF6);
  static const tarjeta = Color(0xFFFFFFFF);
  static const linea = Color(0xFFEDEAE2);
  static const arena = Color(0xFFF2EFE7);
  static const rosa = Color(0xFFFDEBF0);
  static const rosaBorde = Color(0xFFF2BFCB);
  static const rosaTexto = Color(0xFFB3244A);

  // Radios
  static const r = 20.0;
  static const rSm = 14.0;

  // Sombras
  static const sombra = [
    BoxShadow(color: Color(0x0A1C1B18), blurRadius: 2, offset: Offset(0, 1)),
  ];
  static const sombraAlza = [
    BoxShadow(color: Color(0x141C1B18), blurRadius: 28, offset: Offset(0, 10)),
  ];
  static const sombraAmarilla = [
    BoxShadow(color: Color(0x59FFD84D), blurRadius: 26, offset: Offset(0, 10)),
  ];

  // Curva de animación --raya
  static const raya = Cubic(0.22, 1, 0.36, 1);

  // Tipografías
  static const ui = 'DMSans';
  static const display = 'Outfit';

  // Escala tipográfica usada en la web
  static const titulo = TextStyle(
    fontFamily: ui,
    fontSize: 31,
    height: 1.08,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.2,
    color: tinta,
  );
  static const seccion = TextStyle(
    fontFamily: ui,
    fontSize: 12,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.6,
    color: ciruela,
  );
  static const heroSub = TextStyle(
    fontFamily: ui,
    fontSize: 13.5,
    height: 1.55,
    color: muted,
  );
  static const dato = TextStyle(
    fontFamily: ui,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.3,
    color: muted,
  );
  static const cardNombre = TextStyle(
    fontFamily: ui,
    fontSize: 12.5,
    fontWeight: FontWeight.w600,
    height: 1.28,
    letterSpacing: -0.2,
    color: tinta,
  );
  static const cardPrecio = TextStyle(
    fontFamily: ui,
    fontSize: 17,
    fontWeight: FontWeight.w900,
    letterSpacing: -0.7,
    color: tinta,
  );
  static const filaTitulo = TextStyle(
    fontFamily: ui,
    fontSize: 12.5,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
    color: tinta,
  );
  static const filaSub = TextStyle(
    fontFamily: ui,
    fontSize: 11.5,
    color: muted,
  );
}

ThemeData temaCazaofertas() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    fontFamily: Caza.ui,
  );
  return base.copyWith(
    scaffoldBackgroundColor: Caza.papel,
    canvasColor: Caza.papel,
    splashFactory: InkSparkle.splashFactory,
    colorScheme: base.colorScheme.copyWith(
      primary: Caza.amarillo,
      onPrimary: Caza.tinta,
      secondary: Caza.tinta,
      surface: Caza.tarjeta,
      onSurface: Caza.tinta,
    ),
    textTheme: base.textTheme.apply(
      bodyColor: Caza.tinta,
      displayColor: Caza.tinta,
      fontFamily: Caza.ui,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      isDense: true,
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      hintStyle: TextStyle(color: Caza.muted, fontWeight: FontWeight.w500),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Caza.papel,
      surfaceTintColor: Colors.transparent,
    ),
  );
}
