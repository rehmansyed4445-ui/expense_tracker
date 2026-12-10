import 'package:flutter/material.dart';
import 'palette.dart';

/// One ink, one paper. Updated for system dark mode.
class AppInk {
  const AppInk._();

  static const paper = Palette.paper;
  static const paperDeep = Palette.paperDeep;
  static const card = Palette.card;
  static const ink = Palette.ink;
  static const inkSoft = Color(0xFF6E6A61);
  static const rule = Color(0xFFDDD6C8);

  static const accent = Color(0xFF1F4E46);
  static const accentMid = Color(0xFF4E7F74);
  static const accentSoft = Color(0xFFDCE6E2);
  static const accentDeep = Color(0xFF16382F);

  static const eucalyptus = accent;
  static const eucalyptusDeep = accentDeep;
  static const clay = Color(0xFF8A6A3B);
  static const slate = accentMid;
  static const moss = accentMid;
  static const brick = Color(0xFF8C4A38);

  static const incomeLight = accentMid;
  static const incomeDark = Palette.mintAccent;
  static const expenseLight = accent;
  static const expenseDark = Color(0xFFF6B8A8); // Softer red for dark mode

  static Color income(Brightness b) =>
      b == Brightness.dark ? incomeDark : incomeLight;
  static Color expense(Brightness b) =>
      b == Brightness.dark ? expenseDark : expenseLight;

  static const ramp = <Color>[
    Color(0xFF16382F),
    Color(0xFF1F4E46),
    Color(0xFF2F6459),
    Color(0xFF4E7F74),
    Color(0xFF719C92),
    Color(0xFF9ABBB2),
    Color(0xFFC0D5CE),
  ];
}

class AppTheme {
  const AppTheme._();

  static ColorScheme get _lightScheme => const ColorScheme(
    brightness: Brightness.light,
    primary: AppInk.accent,
    onPrimary: Palette.card,
    primaryContainer: AppInk.accentSoft,
    onPrimaryContainer: AppInk.accentDeep,
    secondary: AppInk.accentMid,
    onSecondary: Palette.card,
    secondaryContainer: Color(0xFFE7EFEB),
    onSecondaryContainer: AppInk.accentDeep,
    tertiary: AppInk.accentMid,
    onTertiary: Palette.card,
    tertiaryContainer: Color(0xFFE4EDE9),
    onTertiaryContainer: AppInk.accentDeep,
    error: AppInk.brick,
    onError: Palette.card,
    errorContainer: Color(0xFFF2E3DD),
    onErrorContainer: Color(0xFF5A2C20),
    surface: AppInk.paper,
    onSurface: AppInk.ink,
    onSurfaceVariant: AppInk.inkSoft,
    surfaceContainerLowest: AppInk.card,
    surfaceContainerLow: Color(0xFFF2EEE5),
    surfaceContainer: Color(0xFFEDE8DE),
    surfaceContainerHigh: Color(0xFFE7E1D5),
    surfaceContainerHighest: Color(0xFFE0D9CB),
    outline: Color(0xFFC4BCAA),
    outlineVariant: AppInk.rule,
    inverseSurface: AppInk.ink,
    onInverseSurface: AppInk.paper,
    inversePrimary: Color(0xFF9ABBB2),
    shadow: Colors.black,
    scrim: Colors.black,
  );

  static ColorScheme get _darkScheme => const ColorScheme(
    brightness: Brightness.dark,
    primary: Palette.mintAccent,
    onPrimary: Palette.ink,
    primaryContainer: Palette.tealDark,
    onPrimaryContainer: Palette.mintAccent,
    secondary: Palette.mintAccent,
    onSecondary: Palette.ink,
    secondaryContainer: Color(0xFF1F3A34),
    onSecondaryContainer: Palette.mintAccent,
    tertiary: Palette.mintAccent,
    onTertiary: Palette.ink,
    tertiaryContainer: Color(0xFF1F3A34),
    onTertiaryContainer: Palette.mintAccent,
    error: Color(0xFFF2B8B5),
    onError: Color(0xFF601410),
    errorContainer: Color(0xFF8C1D18),
    onErrorContainer: Color(0xFFF9DEDC),
    surface: Palette.night,
    onSurface: Palette.nightInk,
    onSurfaceVariant: Color(0xFFB0B0B0),
    surfaceContainerLowest: Palette.nightCard,
    surfaceContainerLow: Color(0xFF242424),
    surfaceContainer: Color(0xFF2A2A2A),
    surfaceContainerHigh: Color(0xFF333333),
    surfaceContainerHighest: Color(0xFF3D3D3D),
    outline: Color(0xFF555555),
    outlineVariant: Color(0xFF333333),
    inverseSurface: Palette.nightInk,
    onInverseSurface: Palette.night,
    inversePrimary: Palette.tealLight,
    shadow: Colors.black,
    scrim: Colors.black,
  );

  static ThemeData light() => _build(_lightScheme);
  static ThemeData dark() => _build(_darkScheme);

  static ThemeData _build(ColorScheme s) {
    final r = BorderRadius.circular(16);
    final hairline = BorderSide(color: s.outlineVariant);

    return ThemeData(
      useMaterial3: true,
      colorScheme: s,
      scaffoldBackgroundColor: s.surface,
      canvasColor: s.surface,
      splashColor: s.primary.withValues(alpha: 0.07),
      highlightColor: s.primary.withValues(alpha: 0.04),
      textTheme: Typography.englishLike2021.apply(
        bodyColor: s.onSurface,
        displayColor: s.onSurface,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: s.surface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: s.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: s.onSurface,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: s.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: r, side: hairline),
      ),
      dividerTheme: DividerThemeData(
        color: s.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: s.primary,
          foregroundColor: s.onPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: s.onSurface,
          side: BorderSide(color: s.outline),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: s.primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: s.surfaceContainerLowest,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        hintStyle: TextStyle(color: s.onSurfaceVariant.withValues(alpha: 0.75)),
        labelStyle: TextStyle(color: s.onSurfaceVariant),
        floatingLabelStyle: TextStyle(color: s.primary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: hairline,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: hairline,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: s.primary, width: 1.4),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: s.surfaceContainerLowest,
        selectedColor: s.primaryContainer,
        side: BorderSide(color: s.outlineVariant),
        labelStyle: TextStyle(fontSize: 13, color: s.onSurface),
        secondaryLabelStyle: TextStyle(
          fontSize: 13,
          color: s.onPrimaryContainer,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: s.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: s.surfaceContainerLowest,
        elevation: 0,
        modalElevation: 0,
        dragHandleColor: s.outline,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: s.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: hairline,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        backgroundColor: s.inverseSurface,
        contentTextStyle: TextStyle(color: s.onInverseSurface, fontSize: 13.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: s.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(13),
          side: hairline,
        ),
        textStyle: TextStyle(color: s.onSurface, fontSize: 14),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: s.onSurfaceVariant,
        textColor: s.onSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: s.primary,
        linearTrackColor: s.surfaceContainerHigh,
        circularTrackColor: s.surfaceContainerHigh,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (st) => st.contains(WidgetState.selected)
                ? s.primaryContainer
                : s.surfaceContainerLowest,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (st) => st.contains(WidgetState.selected)
                ? s.onPrimaryContainer
                : s.onSurfaceVariant,
          ),
          side: WidgetStatePropertyAll(BorderSide(color: s.outlineVariant)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}
