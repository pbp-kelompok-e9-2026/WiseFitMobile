import 'package:material_ui/material_ui.dart';

import 'package:google_fonts/google_fonts.dart';

/// Palet WearWise, sama dengan token di `static/css/wearwise.css` dan
/// `carbon_footprint.css` di proyek Django.
class CarbonColors {
  const CarbonColors._();

  static const Color ink = Color(0xFF1B1A17);
  static const Color inkSoft = Color(0xFF5F5A50);
  static const Color ivory = Color(0xFFF4EFE6);
  static const Color ivoryDeep = Color(0xFFEAE3D6);
  static const Color line = Color(0xFFD4C7B0);
  static const Color sage = Color(0xFFA8B8A1);
  static const Color sageDeep = Color(0xFF6E8468);
  static const Color clay = Color(0xFFB2624A);
  static const Color claySoft = Color(0xFFE3C2B5);
  static const Color olive = Color(0xFF6B6A45);
  static const Color track = Color(0xFFCFC7B8);
  static const Color dotOff = Color(0xFFD9D3C4);
  static const Color white = Color(0xFFFFFFFF);

  /// Teks redup di atas latar gelap (drawer): rgba(244, 239, 230, 0.7).
  static const Color onDark = Color(0xB3F4EFE6);
  static const Color onDarkLine = Color(0x47F4EFE6);
}

/// Gaya teks: Instrument Serif untuk judul dan angka besar, Hanken Grotesk untuk isi.
class CarbonText {
  const CarbonText._();

  static TextStyle display(
    double size, {
    Color color = CarbonColors.ink,
    FontStyle? style,
    double height = 1.0,
  }) =>
      GoogleFonts.instrumentSerif(
        fontSize: size,
        color: color,
        fontStyle: style,
        height: height,
        letterSpacing: -size * 0.01,
        fontWeight: FontWeight.w400,
      );

  static TextStyle body(
    double size, {
    Color color = CarbonColors.ink,
    FontWeight weight = FontWeight.w400,
    double height = 1.5,
  }) =>
      GoogleFonts.hankenGrotesk(
        fontSize: size,
        color: color,
        fontWeight: weight,
        height: height,
      );

  /// Label kecil huruf kapital dengan jarak antarhuruf lebar.
  static TextStyle eyebrow({Color color = CarbonColors.ink}) =>
      GoogleFonts.hankenGrotesk(
        fontSize: 11,
        color: color,
        fontWeight: FontWeight.w500,
        letterSpacing: 1.5,
        height: 1.3,
      );
}

class CarbonTheme {
  const CarbonTheme._();

  /// Tema khusus modul Carbon. Dipasang lewat [CarbonThemeScope] supaya
  /// modul lain di aplikasi tidak ikut berubah.
  static final ThemeData data = _build();

  static ThemeData _build() {
    final scheme = ColorScheme.fromSeed(seedColor: CarbonColors.olive).copyWith(
      primary: CarbonColors.ink,
      onPrimary: CarbonColors.ivory,
      secondary: CarbonColors.sageDeep,
      onSecondary: CarbonColors.white,
      surface: CarbonColors.ivory,
      onSurface: CarbonColors.ink,
      error: CarbonColors.clay,
      outline: CarbonColors.line,
      outlineVariant: CarbonColors.line,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: CarbonColors.ivory,
      canvasColor: CarbonColors.ivory,
      dividerColor: CarbonColors.line,
      textTheme: GoogleFonts.hankenGroteskTextTheme(),
    );
  }
}

class CarbonThemeScope extends StatelessWidget {
  const CarbonThemeScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Theme(
        data: CarbonTheme.data,
        child: DefaultTextStyle.merge(
          style: CarbonText.body(16),
          child: child,
        ),
      );
}

/// Route yang membawa tema Carbon, karena halaman yang di-push tidak otomatis
/// mewarisi `Theme` dari halaman pemanggilnya.
Route<T> carbonRoute<T>(Widget page) => MaterialPageRoute<T>(
      builder: (_) => CarbonThemeScope(child: page),
    );
