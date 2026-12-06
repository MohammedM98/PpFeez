// Design system (SPEC §9): dark only, deep navy with a blue glow, glass cards,
// one electric-blue accent. Contrast of every text colour is ≥ 4.5:1 on bgDeep,
// surface and surfaceHigh (checked in test/app/theme_test.dart).
import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  static const bgDeep = Color(0xFF050A1A);
  static const glowTop = Color(0xFF1B3FA8);
  static const glowMid = Color(0xFF0A1638);
  static const surface = Color(0xD9121A2E); // #121A2E at ~85%
  static const surfaceSolid = Color(0xFF121A2E);
  static const surfaceHigh = Color(0xFF1A2440);
  static const border = Color(0x14FFFFFF); // white at 8%
  static const primary = Color(0xFF2D67FA); // #2F6BFF nudged: white on it is 4.7:1
  static const primaryLight = Color(0xFF4D8BFF);
  static const primaryText = Color(0xFF6B9BFF); // links/active text on dark
  static const textPrimary = Color(0xFFFFFFFF);
  static const textSecondary = Color(0xFF8B95B5);
  static const positive = Color(0xFF22C55E);
  static const negative = Color(
    0xFFF87171,
  ); // #EF4444 is < 4.5:1 on surfaceHigh
  static const warning = Color(0xFFF5B83D);
}

abstract final class AppRadius {
  static const card = 22.0;
  static const tile = 16.0;
}

/// Latin text and digits use Inter; Arabic glyphs fall back to IBM Plex Sans Arabic.
const _fontFamily = 'Inter';
const _fallback = ['IBM Plex Sans Arabic'];

/// Base for every explicit style (a style set in a theme does not inherit the font).
const _font = TextStyle(fontFamily: _fontFamily, fontFamilyFallback: _fallback);

/// Animation length that honours the system "remove animations" setting.
Duration motion(BuildContext context, [int ms = 200]) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: ms);

ThemeData appTheme() {
  const scheme = ColorScheme.dark(
    primary: AppColors.primary,
    onPrimary: Colors.white,
    secondary: AppColors.primaryLight,
    surface: AppColors.surfaceSolid,
    onSurface: AppColors.textPrimary,
    onSurfaceVariant: AppColors.textSecondary,
    surfaceContainerHighest: AppColors.surfaceHigh,
    error: AppColors.negative,
    outline: AppColors.border,
  );
  final base = ThemeData(
    colorScheme: scheme,
    brightness: Brightness.dark,
    fontFamily: _fontFamily,
    fontFamilyFallback: _fallback,
    scaffoldBackgroundColor: Colors.transparent,
    materialTapTargetSize: MaterialTapTargetSize.padded,
  );
  final text = base.textTheme.apply(
    bodyColor: AppColors.textPrimary,
    displayColor: AppColors.textPrimary,
    fontFamily: _fontFamily,
    fontFamilyFallback: _fallback,
  );
  return base.copyWith(
    textTheme: text.copyWith(
      titleLarge: text.titleLarge?.copyWith(
        fontWeight: FontWeight.w600,
        fontSize: 20,
      ),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      bodySmall: text.bodySmall?.copyWith(color: AppColors.textSecondary),
      labelMedium: text.labelMedium?.copyWith(color: AppColors.textSecondary),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.tile),
        ),
        textStyle: _font.copyWith(fontWeight: FontWeight.w600, fontSize: 16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        foregroundColor: AppColors.textPrimary,
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.tile),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primaryText,
        minimumSize: const Size(48, 48),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surfaceHigh,
      labelStyle: const TextStyle(color: AppColors.textSecondary),
      hintStyle: const TextStyle(color: AppColors.textSecondary),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.tile),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.tile),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.tile),
        borderSide: const BorderSide(color: AppColors.primaryLight, width: 1.5),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surfaceHigh,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.card),
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surfaceHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.surfaceHigh,
      contentTextStyle: _font.copyWith(color: AppColors.textPrimary),
      actionTextColor: AppColors.primaryText,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.tile),
      ),
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? AppColors.primary
            : AppColors.surfaceSolid,
      ),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.border, space: 1),
    listTileTheme: const ListTileThemeData(
      iconColor: AppColors.textSecondary,
      minVerticalPadding: 12,
    ),
  );
}
