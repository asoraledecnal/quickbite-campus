import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Text styles from docs/design-system.md.
abstract final class AppText {
  static const _f = 'Poppins';

  /// Poppins has no ₱ glyph; Noto Sans draws it (BUG-008).
  static const fallback = ['NotoSans'];
  static const display = TextStyle(fontFamily: _f, fontFamilyFallback: fallback, fontSize: 32, height: 40 / 32, fontWeight: FontWeight.w700, letterSpacing: 2);
  static const h1 = TextStyle(fontFamily: _f, fontFamilyFallback: fallback, fontSize: 24, height: 32 / 24, fontWeight: FontWeight.w700);
  static const h2 = TextStyle(fontFamily: _f, fontFamilyFallback: fallback, fontSize: 20, height: 28 / 20, fontWeight: FontWeight.w600);
  static const bodyLg = TextStyle(fontFamily: _f, fontFamilyFallback: fallback, fontSize: 16, height: 24 / 16, fontWeight: FontWeight.w500);
  static const body = TextStyle(fontFamily: _f, fontFamilyFallback: fallback, fontSize: 14, height: 20 / 14, fontWeight: FontWeight.w400);
  static const caption = TextStyle(fontFamily: _f, fontFamilyFallback: fallback, fontSize: 12, height: 16 / 12, fontWeight: FontWeight.w500);
}

ThemeData buildAppTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.primary,
    onPrimary: Colors.white,
    primaryContainer: AppColors.primarySoft,
    onPrimaryContainer: AppColors.primaryDark,
    secondary: AppColors.accent,
    onSecondary: AppColors.text,
    error: AppColors.primaryDark,
    onError: Colors.white,
    surface: AppColors.surface,
    onSurface: AppColors.text,
    onSurfaceVariant: AppColors.textMuted,
    outline: AppColors.border,
    outlineVariant: AppColors.border,
  );

  final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md));
  const buttonText = TextStyle(fontFamily: 'Poppins', fontFamilyFallback: AppText.fallback, fontSize: 16, fontWeight: FontWeight.w600);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    // BUG-006: 48x48 touch targets on every platform (Flutter shrinks them
    // to 40 on desktop/web by default).
    materialTapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.standard,
    fontFamily: 'Poppins',
    fontFamilyFallback: AppText.fallback,
    scaffoldBackgroundColor: AppColors.background,
    textTheme: const TextTheme(
      displaySmall: AppText.display,
      headlineSmall: AppText.h1,
      titleLarge: AppText.h2,
      titleMedium: AppText.bodyLg,
      bodyLarge: AppText.bodyLg,
      bodyMedium: AppText.body,
      labelMedium: AppText.caption,
      bodySmall: AppText.caption,
    ).apply(bodyColor: AppColors.text, displayColor: AppColors.text),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
          fontFamily: 'Poppins',
          fontFamilyFallback: AppText.fallback, fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.text),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: buttonShape,
        textStyle: buttonText,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AppColors.disabledSoft,
        disabledForegroundColor: AppColors.disabled,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: buttonShape,
        textStyle: buttonText,
        foregroundColor: AppColors.primary,
        backgroundColor: AppColors.surface,
        side: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: AppColors.primary,
        textStyle: buttonText,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      hintStyle: AppText.body.copyWith(color: AppColors.textMuted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
    ),
    chipTheme: const ChipThemeData(
      side: BorderSide(color: AppColors.border),
      shape: StadiumBorder(),
      showCheckmark: false,
    ),
    dividerTheme: const DividerThemeData(color: AppColors.border, space: 1, thickness: 1),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      indicatorColor: AppColors.primarySoft,
      height: 64,
      labelTextStyle: WidgetStateProperty.resolveWith((s) => AppText.caption.copyWith(
            color: s.contains(WidgetState.selected) ? AppColors.primary : AppColors.textMuted,
          )),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
            color: s.contains(WidgetState.selected) ? AppColors.primary : AppColors.textMuted,
          )),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
