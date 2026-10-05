import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

const blue = Color(0xFF2F6BFF);
const green = Color(0xFF17A65A);
const purple = Color(0xFF7B5CFA);
const coral = Color(0xFFFF4F5E);
const gold = Color(0xFFFFAE1A);

const winColor = Color(0xFF17A65A);
const loseColor = Color(0xFFE5384F);
const drawColor = Color(0xFFE8920C);

const radius = 24.0;
const font = 'Nunito';

List<BoxShadow> softShadow(BuildContext context, [double strength = 1]) => [
  BoxShadow(
    color: Theme.of(context).brightness == Brightness.dark
        ? Colors.black.withValues(alpha: 0.35 * strength)
        : const Color(0xFF1A2550).withValues(alpha: 0.08 * strength),
    blurRadius: 28,
    offset: const Offset(0, 10),
  ),
];

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final ink = dark ? const Color(0xFFEEF1F8) : const Color(0xFF111629);
  final scheme = ColorScheme(
    brightness: brightness,
    primary: blue,
    onPrimary: Colors.white,
    primaryContainer: dark ? const Color(0xFF1C2D5C) : const Color(0xFFDDE7FF),
    onPrimaryContainer: dark ? const Color(0xFFD5E1FF) : const Color(0xFF0B2A73),
    secondary: green,
    onSecondary: Colors.white,
    secondaryContainer: dark ? const Color(0xFF123825) : const Color(0xFFD6F5E4),
    onSecondaryContainer: dark ? const Color(0xFFC4F0D8) : const Color(0xFF07391E),
    tertiary: purple,
    onTertiary: Colors.white,
    tertiaryContainer: dark ? const Color(0xFF2B2158) : const Color(0xFFEAE4FF),
    onTertiaryContainer: dark ? const Color(0xFFE2DAFF) : const Color(0xFF2A1A72),
    error: loseColor,
    onError: Colors.white,
    surface: dark ? const Color(0xFF0A0D16) : const Color(0xFFECEFF5),
    onSurface: ink,
    onSurfaceVariant: dark ? const Color(0xFF9BA4BF) : const Color(0xFF5B6480),
    surfaceContainerLowest: dark ? const Color(0xFF0E1220) : Colors.white,
    surfaceContainerLow: dark ? const Color(0xFF171D2D) : Colors.white,
    surfaceContainer: dark ? const Color(0xFF20273A) : const Color(0xFFE0E5EF),
    surfaceContainerHigh: dark ? const Color(0xFF283047) : const Color(0xFFD6DCE8),
    surfaceContainerHighest: dark ? const Color(0xFF313A54) : const Color(0xFFCBD3E1),
    outline: dark ? const Color(0xFF4A5371) : const Color(0xFF9AA2B8),
    outlineVariant: dark ? const Color(0xFF232A3F) : const Color(0xFFE1E6F0),
    inverseSurface: dark ? const Color(0xFFEEF1F8) : const Color(0xFF181D2E),
    onInverseSurface: dark ? const Color(0xFF111629) : Colors.white,
    shadow: Colors.black,
  );

  final base = ThemeData(brightness: brightness, fontFamily: font).textTheme;
  TextStyle? weight(TextStyle? s, FontWeight w, [double? spacing]) =>
      s?.copyWith(fontWeight: w, color: ink, letterSpacing: spacing);
  final text = base.copyWith(
    displayLarge: weight(base.displayLarge, FontWeight.w900, -1),
    displayMedium: weight(base.displayMedium, FontWeight.w900, -0.8),
    displaySmall: weight(base.displaySmall, FontWeight.w900, -0.5),
    headlineLarge: weight(base.headlineLarge, FontWeight.w900, -0.5),
    headlineMedium: weight(base.headlineMedium, FontWeight.w900, -0.3),
    headlineSmall: weight(base.headlineSmall, FontWeight.w800, -0.2),
    titleLarge: weight(base.titleLarge, FontWeight.w800),
    titleMedium: weight(base.titleMedium, FontWeight.w800),
    titleSmall: weight(base.titleSmall, FontWeight.w700),
    bodyLarge: weight(base.bodyLarge, FontWeight.w600),
    bodyMedium: weight(base.bodyMedium, FontWeight.w600),
    bodySmall: weight(base.bodySmall, FontWeight.w600),
    labelLarge: weight(base.labelLarge, FontWeight.w800),
    labelMedium: weight(base.labelMedium, FontWeight.w700),
    labelSmall: weight(base.labelSmall, FontWeight.w700),
  );

  const pill = StadiumBorder();
  const buttonText = TextStyle(fontFamily: font, fontSize: 16, fontWeight: FontWeight.w800);
  final field = OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: font,
    textTheme: text,
    scaffoldBackgroundColor: scheme.surface,
    splashFactory: InkSparkle.splashFactory,
    hoverColor: ink.withValues(alpha: dark ? 0.08 : 0.05),
    highlightColor: ink.withValues(alpha: dark ? 0.1 : 0.07),
    splashColor: ink.withValues(alpha: dark ? 0.12 : 0.08),
    focusColor: ink.withValues(alpha: 0.12),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: text.titleLarge?.copyWith(fontSize: 22, fontWeight: FontWeight.w900),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: ink, minimumSize: const Size(48, 48)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 56),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        shape: pill,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 56),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        shape: pill,
        foregroundColor: ink,
        side: BorderSide(color: scheme.surfaceContainerHighest, width: 1.5),
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(shape: pill, textStyle: buttonText, minimumSize: const Size(48, 44)),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: ink,
      foregroundColor: scheme.surface,
      elevation: 2,
      highlightElevation: 4,
      shape: pill,
      extendedTextStyle: buttonText,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerLow,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      border: field,
      enabledBorder: field,
      focusedBorder: field.copyWith(borderSide: const BorderSide(color: blue, width: 2)),
      errorBorder: field.copyWith(borderSide: const BorderSide(color: loseColor, width: 1.5)),
      focusedErrorBorder: field.copyWith(borderSide: const BorderSide(color: loseColor, width: 2)),
      labelStyle: TextStyle(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w700),
      floatingLabelStyle: WidgetStateTextStyle.resolveWith(
        (states) => TextStyle(
          color: states.contains(WidgetState.error)
              ? loseColor
              : states.contains(WidgetState.focused)
              ? blue
              : scheme.onSurfaceVariant,
          fontWeight: FontWeight.w800,
        ),
      ),
      hintStyle: TextStyle(color: scheme.outline, fontWeight: FontWeight.w600),
      helperStyle: TextStyle(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w600),
      prefixIconColor: scheme.onSurfaceVariant,
      suffixStyle: TextStyle(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w800),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: blue,
      selectionColor: blue.withValues(alpha: 0.3),
      selectionHandleColor: blue,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Colors.white : scheme.outline,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? green : scheme.surfaceContainerHighest,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      showDragHandle: true,
      dragHandleColor: scheme.outline.withValues(alpha: 0.5),
      dragHandleSize: const Size(40, 5),
      backgroundColor: dark ? const Color(0xFF151A28) : const Color(0xFFF2F4F9),
      modalBarrierColor: Colors.black.withValues(alpha: 0.45),
      constraints: const BoxConstraints(maxWidth: 560),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: scheme.inverseSurface,
      contentTextStyle: TextStyle(fontFamily: font, color: scheme.onInverseSurface, fontWeight: FontWeight.w700),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      width: 420,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: scheme.inverseSurface, borderRadius: BorderRadius.circular(10)),
      textStyle: TextStyle(fontFamily: font, color: scheme.onInverseSurface, fontWeight: FontWeight.w700),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: blue, circularTrackColor: Colors.transparent),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1, thickness: 1),
    listTileTheme: ListTileThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      titleTextStyle: text.bodyLarge?.copyWith(fontWeight: FontWeight.w800),
      subtitleTextStyle: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
      iconColor: scheme.onSurfaceVariant,
    ),
    scrollbarTheme: ScrollbarThemeData(
      radius: const Radius.circular(8),
      thumbColor: WidgetStatePropertyAll(scheme.outline.withValues(alpha: 0.5)),
    ),
  );
}
