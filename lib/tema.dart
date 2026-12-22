// Colori e caratteri: grafite e rosso da camera oscura.

import 'package:material_ui/material_ui.dart';

class Tinte extends ThemeExtension<Tinte> {
  const Tinte({required this.tenue, required this.linea, required this.fondo, required this.suRosso});
  final Color tenue, linea, fondo, suRosso;

  static Tinte di(BuildContext c) => Theme.of(c).extension<Tinte>()!;

  @override
  Tinte copyWith() => this;
  @override
  Tinte lerp(Tinte? altro, double t) => t < 0.5 ? this : altro ?? this;
}

const rossoMenu = Color(0xFFC4201B);

ThemeData tema(Brightness b) {
  final chiaro = b == Brightness.light;
  final sfondo = chiaro ? Colors.white : const Color(0xFF161515);
  final testo = chiaro ? const Color(0xFF1C1A1A) : const Color(0xFFF1EDED);
  final rosso = chiaro ? rossoMenu : const Color(0xFFFF5A4F);
  final tinte = Tinte(
    tenue: chiaro ? const Color(0xFF645E5E) : const Color(0xFFAAA1A1),
    linea: chiaro ? const Color(0xFFDCD7D7) : const Color(0xFF3A3535),
    fondo: chiaro ? const Color(0xFFF3F0F0) : const Color(0xFF211F1F),
    suRosso: chiaro ? Colors.white : const Color(0xFF1A0504),
  );
  TextStyle titolo(double n) =>
      TextStyle(fontFamily: 'BarlowSemiCondensed', fontSize: n, height: 1.1, fontWeight: FontWeight.w600, color: testo);
  final forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(6));
  return ThemeData(
    brightness: b,
    fontFamily: 'Barlow',
    scaffoldBackgroundColor: sfondo,
    dividerColor: tinte.linea,
    colorScheme: ColorScheme.fromSeed(
      seedColor: rosso,
      brightness: b,
    ).copyWith(primary: rosso, onPrimary: tinte.suRosso, surface: sfondo, onSurface: testo, outline: tinte.linea),
    textTheme: TextTheme(
      headlineLarge: titolo(34),
      headlineMedium: titolo(26),
      titleLarge: titolo(20),
      bodyLarge: TextStyle(fontSize: 16, color: testo),
      bodyMedium: TextStyle(fontSize: 16, color: testo),
      bodySmall: TextStyle(fontSize: 14, color: tinte.tenue),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: forma,
        minimumSize: const Size(0, 44),
        textStyle: const TextStyle(fontFamily: 'Barlow', fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: forma,
        foregroundColor: testo,
        side: BorderSide(color: tinte.linea),
        minimumSize: const Size(0, 44),
        textStyle: const TextStyle(fontFamily: 'Barlow', fontSize: 16),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        shape: WidgetStatePropertyAll(forma),
        side: WidgetStatePropertyAll(BorderSide(color: tinte.linea)),
        textStyle: const WidgetStatePropertyAll(TextStyle(fontFamily: 'Barlow', fontSize: 16)),
        backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? testo : sfondo),
        foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? sfondo : testo),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: sfondo,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: testo, borderRadius: BorderRadius.circular(5)),
      textStyle: TextStyle(fontFamily: 'Barlow', fontSize: 14, color: sfondo),
      waitDuration: const Duration(milliseconds: 150),
    ),
    extensions: [tinte],
  );
}
