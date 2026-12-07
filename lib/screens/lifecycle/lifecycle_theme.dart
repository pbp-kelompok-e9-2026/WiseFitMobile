import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// Warna Modul 4 sesuai desain Figma WiseFit (layar 07 dan 08).
class LifecycleColors {
  const LifecycleColors._();

  static const Color ink = Color(0xFF1B1A17);
  static const Color inkSoft = Color(0xFF5F5A50);
  static const Color ivory = Color(0xFFF4EFE6);
  static const Color line = Color(0xFFCFC7B8);
  static const Color white = Color(0xFFFFFFFF);

  /// Warna lingkaran alur Wear → Repair → Reuse → Recycle.
  static const Color wear = Color(0xFFD4C7B0);
  static const Color repair = Color(0xFFCC9980);
  static const Color reuse = Color(0xFF85875C);
  static const Color recycle = Color(0xFFA8B8A1);

  static const Color repairSoft = Color(0xFFE3C3B4);
  static const Color repairText = Color(0xFFB2624A);
  static const Color reuseSoft = Color(0xFFDFE5D9);
  static const Color reuseText = Color(0xFF6E8468);
  static const Color recycleSoft = Color(0xFFE2E1D3);
  static const Color recycleText = Color(0xFF6B6A45);

  /// Latar kotak "Rekomendasi otomatis" di formulir.
  static const Color recommendationBox = Color(0x8CE3C3B4);
}

/// Gaya teks: Instrument Serif untuk judul, Hanken Grotesk untuk isi.
class LifecycleText {
  const LifecycleText._();

  /// Dimatikan di test supaya tidak mengunduh font dari internet.
  static bool useGoogleFonts = true;

  static TextStyle serif(double size, {Color color = LifecycleColors.ink}) {
    final base = TextStyle(fontSize: size, color: color, height: 1.1);
    return useGoogleFonts ? GoogleFonts.instrumentSerif(textStyle: base) : base;
  }

  static TextStyle sans(
    double size, {
    Color color = LifecycleColors.ink,
    FontWeight weight = FontWeight.w400,
    double? letterSpacing,
    double? height,
  }) {
    final base = TextStyle(
      fontSize: size,
      color: color,
      fontWeight: weight,
      letterSpacing: letterSpacing,
      height: height,
    );
    return useGoogleFonts ? GoogleFonts.hankenGrotesk(textStyle: base) : base;
  }

  /// Label kecil huruf kapital, misalnya "PAKAIAN" atau "LIFECYCLE".
  static TextStyle caps(double size, {Color color = LifecycleColors.inkSoft}) =>
      sans(
        size,
        color: color,
        weight: FontWeight.w500,
        letterSpacing: size * 0.14,
      );
}

/// Warna latar dan teks badge untuk tiap rekomendasi.
({Color background, Color foreground}) recommendationColors(
  String recommendation,
) {
  switch (recommendation) {
    case 'reuse':
      return (
        background: LifecycleColors.reuseSoft,
        foreground: LifecycleColors.reuseText,
      );
    case 'recycle':
      return (
        background: LifecycleColors.recycleSoft,
        foreground: LifecycleColors.recycleText,
      );
    default:
      return (
        background: LifecycleColors.repairSoft,
        foreground: LifecycleColors.repairText,
      );
  }
}
