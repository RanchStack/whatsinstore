import 'package:flutter/material.dart';
import 'package:whats_in_store_app/brand/wordmark.dart';

/// Brand palette. Text on yellow and green is always [ink]; text on solid rose
/// is white. Green/rose text on white uses the *Ink shades (WCAG AA).
class AppColors {
  /// Primary: buttons, links, header, brand mark.
  static const primary = Color(0xFF3634BD);
  static const primaryWash = Color(0xFFEDEDFB);

  /// Discovery: requests, highlights, the main floating action.
  static const discovery = Color(0xFFFFD02F);
  static const discoveryWash = Color(0xFFFFF6D6);

  /// Availability: in stock, answered.
  static const availability = Color(0xFF55DE80);
  static const availabilityWash = Color(0xFFD9F8E3);
  static const availabilityInk = Color(0xFF1C7A3E);

  /// Rose: low stock, sold out, errors. White text on solid rose;
  /// [roseInk] for rose text on white or on [roseWash].
  static const rose = Color(0xFFF04473);
  static const roseWash = Color(0xFFFDE3EA);
  static const roseInk = Color(0xFFA3183F);

  /// Canvas: page and card background.
  static const canvas = Color(0xFFFFFFFF);
  static const surface = Color(0xFFF5F5FA);
  static const line = Color(0xFFE4E4EE);

  /// Text: dark indigo, and a softer indigo-grey for secondary text.
  static const ink = Color(0xFF1C1B4D);
  static const muted = Color(0xFF5B5A8A);
  static const error = roseInk;
}

/// The type split: Nunito (the theme default) for headings and body text;
/// Roboto in spaced capitals for taglines and small labels. Pass the text
/// already in capitals (e.g. `'...'.toUpperCase()`).
class AppText {
  /// Spaced capitals in Roboto: taglines, eyebrows, small section labels.
  static TextStyle caps({double size = 12, Color color = AppColors.muted}) =>
      TextStyle(
        fontFamily: 'Roboto',
        fontSize: size,
        fontWeight: FontWeight.w600,
        letterSpacing: size * 0.08,
        height: 1.3,
        color: color,
      );
}

OutlineInputBorder _field(Color color, {double width = 1}) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color, width: width),
    );

ThemeData buildTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.primary,
    onPrimary: Colors.white,
    primaryContainer: AppColors.primaryWash,
    onPrimaryContainer: AppColors.ink,
    secondary: AppColors.discovery,
    onSecondary: AppColors.ink,
    secondaryContainer: AppColors.discoveryWash,
    onSecondaryContainer: AppColors.ink,
    tertiary: AppColors.availability,
    onTertiary: AppColors.ink,
    error: AppColors.error,
    onError: Colors.white,
    surface: AppColors.canvas,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.muted,
    outline: AppColors.line,
    outlineVariant: AppColors.line,
    surfaceContainerLowest: AppColors.canvas,
    surfaceContainerLow: AppColors.canvas,
    surfaceContainer: AppColors.surface,
    surfaceContainerHigh: AppColors.surface,
    surfaceContainerHighest: AppColors.surface,
  );

  final rounded = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
  );
  // Nunito throughout, the same family as the wordmark.
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: WordmarkStyle.fontFamily,
  );

  // Styles set on components replace the base style, so each names the font.
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.canvas,
    textTheme: base.textTheme
        .apply(bodyColor: AppColors.ink, displayColor: AppColors.ink)
        .copyWith(
          headlineMedium: base.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
          headlineSmall: base.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
          titleMedium: base.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.canvas,
      foregroundColor: AppColors.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      shape: Border(bottom: BorderSide(color: AppColors.line)),
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: WordmarkStyle.fontFamily,
        color: AppColors.ink,
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.canvas,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.line),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        iconColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(64, 48),
        shape: rounded,
        textStyle: const TextStyle(
          fontFamily: WordmarkStyle.fontFamily,
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        side: const BorderSide(color: AppColors.primary, width: 1.5),
        minimumSize: const Size(64, 48),
        shape: rounded,
        textStyle: const TextStyle(
          fontFamily: WordmarkStyle.fontFamily,
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        textStyle: const TextStyle(
          fontFamily: WordmarkStyle.fontFamily,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColors.discovery,
      foregroundColor: AppColors.ink,
      elevation: 2,
      shape: rounded,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.canvas,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 72,
      indicatorColor: AppColors.primaryWash,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: WordmarkStyle.fontFamily,
          fontSize: 12,
          fontWeight:
              states.contains(WidgetState.selected)
                  ? FontWeight.w800
                  : FontWeight.w600,
          color:
              states.contains(WidgetState.selected)
                  ? AppColors.primary
                  : AppColors.muted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color:
              states.contains(WidgetState.selected)
                  ? AppColors.primary
                  : AppColors.muted,
        ),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      labelPadding: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      backgroundColor: AppColors.canvas,
      selectedColor: AppColors.primaryWash,
      side: const BorderSide(color: AppColors.line),
      labelStyle: const TextStyle(
        fontFamily: WordmarkStyle.fontFamily,
        color: AppColors.ink,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    // Outlined, rounded fields that match the buttons (12px corners, 48px+).
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.canvas,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      floatingLabelStyle: const TextStyle(color: AppColors.primary),
      border: _field(AppColors.line),
      enabledBorder: _field(AppColors.line),
      focusedBorder: _field(AppColors.primary, width: 2),
      errorBorder: _field(AppColors.error),
      focusedErrorBorder: _field(AppColors.error, width: 2),
      disabledBorder: _field(AppColors.line.withValues(alpha: 0.6)),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.primary,
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: AppColors.ink,
      contentTextStyle: TextStyle(
        fontFamily: WordmarkStyle.fontFamily,
        color: Colors.white,
      ),
      behavior: SnackBarBehavior.floating,
    ),
    dividerTheme: const DividerThemeData(color: AppColors.line),
  );
}

/// Small pill with an icon (yellow unless given), used for "requested" /
/// "answered" badges.
class AppBadge extends StatelessWidget {
  final IconData icon;
  final String? label;
  final Color color;

  const AppBadge({
    required this.icon,
    this.label,
    this.color = AppColors.discovery,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: label == null ? 4 : 8,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.ink, size: 18),
          if (label != null) ...[
            const SizedBox(width: 4),
            Text(
              label!,
              style: const TextStyle(
                color: AppColors.ink,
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
