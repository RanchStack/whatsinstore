import 'package:flutter/material.dart';

/// Ranchstack palette (from the logo), plus a deeper teal that keeps white text
/// and small text readable (WCAG AA).
class AppColors {
  static const charcoal = Color(0xFF1E2121);
  static const charcoalSoft = Color(0xFF353A3A);
  static const bone = Color(0xFFF1EDEB);
  static const page = Color(0xFFF7F5F3);
  static const card = Color(0xFFFFFFFF);
  static const line = Color(0xFFE2DDD9);

  /// Logo teal: accents, badges, selected chips. Not for small text on light backgrounds.
  static const teal = Color(0xFF3DA1A5);

  /// Buttons, links and small teal text.
  static const tealDeep = Color(0xFF277478);
  static const tealWash = Color(0xFFDCEFEF);

  static const muted = Color(0xFF5F6463);
  static const error = Color(0xFFB4474A);
}

ThemeData buildTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.tealDeep,
    onPrimary: Colors.white,
    primaryContainer: AppColors.tealWash,
    onPrimaryContainer: AppColors.charcoal,
    secondary: AppColors.charcoal,
    onSecondary: AppColors.bone,
    secondaryContainer: AppColors.tealWash,
    onSecondaryContainer: AppColors.charcoal,
    tertiary: AppColors.teal,
    onTertiary: AppColors.charcoal,
    error: AppColors.error,
    onError: Colors.white,
    surface: AppColors.page,
    onSurface: AppColors.charcoal,
    onSurfaceVariant: AppColors.muted,
    outline: AppColors.line,
    outlineVariant: AppColors.line,
    surfaceContainerLowest: AppColors.card,
    surfaceContainerLow: AppColors.card,
    surfaceContainer: AppColors.bone,
    surfaceContainerHigh: AppColors.bone,
    surfaceContainerHighest: AppColors.bone,
  );

  final rounded = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme);

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.page,
    textTheme: base.textTheme
        .apply(bodyColor: AppColors.charcoal, displayColor: AppColors.charcoal)
        .copyWith(
          headlineMedium: base.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.charcoal,
          ),
          headlineSmall: base.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.charcoal,
          ),
          titleMedium: base.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.charcoal,
          ),
        ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.charcoal,
      foregroundColor: AppColors.bone,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: AppColors.bone,
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.card,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.line),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.tealDeep,
        foregroundColor: Colors.white,
        iconColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(64, 48),
        shape: rounded,
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.charcoal,
        side: const BorderSide(color: AppColors.charcoal),
        minimumSize: const Size(64, 48),
        shape: rounded,
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.tealDeep,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColors.charcoal,
      foregroundColor: AppColors.bone,
      shape: rounded,
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: AppColors.card,
      selectedColor: AppColors.tealWash,
      side: const BorderSide(color: AppColors.line),
      labelStyle: const TextStyle(color: AppColors.charcoal),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      floatingLabelStyle: TextStyle(color: AppColors.tealDeep),
      focusedBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: AppColors.tealDeep, width: 2),
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.teal,
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: AppColors.charcoal,
      contentTextStyle: TextStyle(color: AppColors.bone),
      behavior: SnackBarBehavior.floating,
    ),
    dividerTheme: const DividerThemeData(color: AppColors.line),
  );
}

/// Small teal pill with an icon, used for "requested" / "answered" badges.
class AppBadge extends StatelessWidget {
  final IconData icon;
  final String? label;

  const AppBadge({required this.icon, this.label, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: label == null ? 4 : 8,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: AppColors.teal,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 18),
          if (label != null) ...[
            const SizedBox(width: 4),
            Text(
              label!,
              style: const TextStyle(
                color: AppColors.charcoal,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
