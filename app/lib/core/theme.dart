import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Look and feel, taken from the Worli Dairy brand: deep navy from the logo,
/// white rounded cards on a soft watercolour farm picture, warm cream and a
/// rust brown for prices. Riders get a dark navy version for early mornings.
class AppColors {
  static const navy = Color(0xFF111B50); // main brand colour (buttons, selected tab)
  static const navyDeep = Color(0xFF0B1238);
  static const navyLight = Color(0xFFE4E7F4); // pale navy tint for chips and icon circles
  static const periwinkle = Color(0xFF4B5BA6); // secondary blue
  static const gold = Color(0xFFE0A63B);
  static const goldLight = Color(0xFFFCEFD4); // cream notice boxes
  static const rust = Color(0xFF8A4A18); // prices
  static const cream = Color(0xFFFBF8F3);
  static const tile = Color(0xFFF0EDEA); // warm grey list rows
  static const ink = Color(0xFF1B1B20);
  static const muted = Color(0xFF65636B);
  static const line = Color(0xFFE3E1E8);
  static const success = Color(0xFF3F6B34);
  static const successLight = Color(0xFFE5EFDF);
  static const red = Color(0xFFB3392B);
  static const redLight = Color(0xFFF8E1DD);
}

class AppTheme {
  static const fontFamily = 'Figtree';

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.navy,
      primary: AppColors.navy,
      onPrimary: Colors.white,
      secondary: AppColors.gold,
      surface: Colors.white,
      error: AppColors.red,
    );
    // Scaffolds are see-through so the farm picture shows behind every screen.
    return _base(scheme, Colors.transparent);
  }

  /// Dark navy with a gold accent and big touch targets, for riders.
  static ThemeData riderDark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.navy,
      brightness: Brightness.dark,
      primary: const Color(0xFFF1C363),
      onPrimary: const Color(0xFF1B1400),
      surface: const Color(0xFF151C4A),
      error: const Color(0xFFFF8A72),
    );
    final base = _base(scheme, const Color(0xFF0B1033));
    return base.copyWith(
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(60),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(60),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }

  static ThemeData _base(ColorScheme scheme, Color background) {
    final dark = scheme.brightness == Brightness.dark;
    final onSurface = dark ? scheme.onSurface : AppColors.ink;
    final border = dark ? scheme.outlineVariant : const Color(0xFF9A98A0);
    final accent = dark ? scheme.primary : AppColors.navy;
    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      // Screens fade forward on every platform, phone and web alike.
      pageTransitionsTheme: PageTransitionsTheme(builders: {
        for (final p in TargetPlatform.values) p: const FadeForwardsPageTransitionsBuilder(),
      }),
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: onSurface,
        // Dark status-bar icons on the light picture, light ones on the dark rider theme.
        systemOverlayStyle: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(fontFamily: fontFamily, fontSize: 21, fontWeight: FontWeight.w500, color: onSurface),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: dark ? scheme.outlineVariant.withValues(alpha: 0.4) : AppColors.line),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          textStyle: const TextStyle(fontFamily: fontFamily, fontSize: 17, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          foregroundColor: accent,
          backgroundColor: dark ? null : Colors.white,
          side: BorderSide(color: dark ? scheme.outline : AppColors.line, width: 1.2),
          textStyle: const TextStyle(fontFamily: fontFamily, fontSize: 17, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent,
          textStyle: const TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: accent, width: 1.8)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? const Color(0xFF2A3270) : AppColors.navyDeep,
        contentTextStyle: const TextStyle(fontFamily: fontFamily, fontSize: 15, color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: dark ? scheme.surface : const Color(0xF7FFFFFF),
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        height: 72,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: fontFamily,
            fontSize: 13,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? accent : AppColors.muted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(size: 28, color: selected ? accent : const Color(0xFF6E6C74));
        }),
      ),
      navigationDrawerTheme: const NavigationDrawerThemeData(indicatorColor: AppColors.navyLight),
      navigationRailTheme: const NavigationRailThemeData(indicatorColor: AppColors.navyLight),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
          backgroundColor: dark
              ? null
              : WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.navy : Colors.white),
          foregroundColor: dark
              ? null
              : WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : AppColors.navy),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : null),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? accent : null),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: const BorderSide(color: AppColors.line),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: accent),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accent,
        foregroundColor: dark ? scheme.onPrimary : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      dividerTheme: DividerThemeData(color: dark ? null : AppColors.line, space: 1),
    );
  }
}
