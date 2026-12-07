import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

class WiseFitStyle {
  static const ink = Color(0xff1b1a17);
  static const soft = Color(0xff5f5a50);
  static const paper = Color(0xfff4efe6);
  static const deep = Color(0xffeae3d6);
  static const line = Color(0xffd4c7b0);
  static const sage = Color(0xffa8b8a1);
  static const olive = Color(0xff6b6a45);
  static const clay = Color(0xffb2624a);
  static const blush = Color(0xffe3c2b5);

  static TextStyle display(double size) => TextStyle(
    fontFamily: 'InstrumentSerif',
    fontSize: size,
    height: 1.12,
    fontWeight: FontWeight.w400,
    color: ink,
    letterSpacing: -.35,
  );

  static ThemeData theme() {
    final base = ThemeData(useMaterial3: true).textTheme
        .apply(fontFamily: 'HankenGrotesk', bodyColor: ink, displayColor: ink);
    final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(6),
    );
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(6),
      borderSide: const BorderSide(color: line),
    );
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'HankenGrotesk',
      scaffoldBackgroundColor: paper,
      colorScheme: ColorScheme.fromSeed(seedColor: olive, surface: paper)
          .copyWith(
            primary: ink,
            onPrimary: paper,
            secondary: olive,
            onSecondary: paper,
            onSurface: ink,
            outline: line,
            outlineVariant: line,
            error: clay,
            surfaceContainerHighest: deep,
          ),
      textTheme: base.copyWith(
        displayLarge: display(64),
        displayMedium: display(52),
        displaySmall: display(44),
        headlineLarge: display(40),
        headlineMedium: display(34),
        headlineSmall: display(28),
        titleLarge: display(26),
        titleMedium: base.titleMedium?.copyWith(
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: base.bodyLarge?.copyWith(fontSize: 16, height: 1.55),
        bodyMedium: base.bodyMedium?.copyWith(fontSize: 14, height: 1.5),
        labelLarge: base.labelLarge?.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: paper,
        foregroundColor: ink,
        scrolledUnderElevation: 0,
        toolbarHeight: 64,
        centerTitle: false,
        shape: const Border(bottom: BorderSide(color: line)),
        titleTextStyle: base.titleMedium?.copyWith(
          fontSize: 17,
          fontWeight: FontWeight.w500,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xfffffcf7),
        border: border,
        enabledBorder: border,
        disabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: ink, width: 1.5),
        ),
        errorBorder: border.copyWith(borderSide: const BorderSide(color: clay)),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 17,
        ),
        labelStyle: base.bodyMedium?.copyWith(color: soft),
        helperStyle: base.bodySmall?.copyWith(color: soft, height: 1.4),
        errorMaxLines: 3,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: ink,
          foregroundColor: paper,
          minimumSize: const Size(48, 50),
          shape: rounded,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          side: const BorderSide(color: line),
          minimumSize: const Size(48, 48),
          shape: rounded,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: const Color(0xfffffcf7),
        margin: const EdgeInsets.only(bottom: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: line),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: ink,
        foregroundColor: paper,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: paper,
        indicatorColor: sage,
        elevation: 0,
        height: 76,
        labelTextStyle: WidgetStateProperty.all(base.labelMedium),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: paper,
        selectedColor: sage,
        side: const BorderSide(color: line),
        shape: const StadiumBorder(),
        labelStyle: base.labelMedium,
      ),
      dividerTheme: const DividerThemeData(color: line, thickness: 1),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: olive),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: ink,
        contentTextStyle: base.bodyMedium?.copyWith(color: paper),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: paper,
        shape: rounded,
        titleTextStyle: display(30),
      ),
      bottomSheetTheme: const BottomSheetThemeData(backgroundColor: paper),
    );
  }

  static void registerFontLicenses() {
    LicenseRegistry.addLicense(() async* {
      for (final family in ['InstrumentSerif', 'HankenGrotesk']) {
        yield LicenseEntryWithLineBreaks([
          family,
        ], await rootBundle.loadString('assets/fonts/$family-OFL.txt'));
      }
    });
  }
}
