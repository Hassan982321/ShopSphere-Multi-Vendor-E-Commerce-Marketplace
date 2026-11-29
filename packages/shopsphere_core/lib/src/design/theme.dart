import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'tokens.dart';

/// Builds the Material 3 theme shared by the customer, seller and admin apps.
/// Poppins is used for headings and titles, Inter for body text, prices and labels.
ThemeData buildShopSphereTheme() {
  final poppins = GoogleFonts.poppinsTextTheme();
  final inter = GoogleFonts.interTextTheme();
  TextStyle h(TextStyle? base, double size, FontWeight w, [double? height]) =>
      (base ?? const TextStyle()).copyWith(fontSize: size, fontWeight: w, color: AppColors.navy, height: height);
  TextStyle b(TextStyle? base, double size, FontWeight w, {Color color = AppColors.text, double? height}) =>
      (base ?? const TextStyle()).copyWith(fontSize: size, fontWeight: w, color: color, height: height);

  final textTheme = TextTheme(
    displaySmall: h(poppins.displaySmall, 26, FontWeight.w600, 1.3),
    headlineMedium: h(poppins.headlineMedium, 22, FontWeight.w600, 1.3),
    headlineSmall: h(poppins.headlineSmall, 20, FontWeight.w600, 1.35),
    titleLarge: h(poppins.titleLarge, 17, FontWeight.w600, 1.35),
    titleMedium: h(poppins.titleMedium, 15, FontWeight.w600, 1.4),
    titleSmall: h(poppins.titleSmall, 14, FontWeight.w500, 1.4),
    bodyLarge: b(inter.bodyLarge, 15, FontWeight.w400, height: 1.5),
    bodyMedium: b(inter.bodyMedium, 14, FontWeight.w400, height: 1.5),
    bodySmall: b(inter.bodySmall, 12, FontWeight.w400, color: AppColors.textSecondary, height: 1.45),
    labelLarge: b(inter.labelLarge, 14, FontWeight.w600),
    labelMedium: b(inter.labelMedium, 12, FontWeight.w600),
    labelSmall: b(inter.labelSmall, 11, FontWeight.w600, color: AppColors.textSecondary),
  );

  final scheme = ColorScheme.fromSeed(seedColor: AppColors.primary, brightness: Brightness.light).copyWith(
    primary: AppColors.primary,
    onPrimary: Colors.white,
    secondary: AppColors.secondary,
    onSecondary: Colors.white,
    primaryContainer: AppColors.lightBlue,
    onPrimaryContainer: AppColors.navy,
    surface: AppColors.card,
    onSurface: AppColors.text,
    surfaceContainerLowest: AppColors.card,
    surfaceContainerLow: AppColors.background,
    surfaceContainer: AppColors.background,
    surfaceContainerHigh: AppColors.card,
    surfaceContainerHighest: AppColors.imageTile,
    outline: AppColors.divider,
    outlineVariant: AppColors.divider,
    error: AppColors.error,
  );

  final buttonShape = RoundedRectangleBorder(borderRadius: AppRadius.button);
  const buttonPadding = EdgeInsets.symmetric(horizontal: 20, vertical: 14);
  final buttonText = textTheme.labelLarge!.copyWith(fontSize: 14);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    textTheme: textTheme,
    splashFactory: InkSparkle.splashFactory,
    visualDensity: VisualDensity.standard,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      foregroundColor: AppColors.text,
      titleTextStyle: textTheme.titleLarge,
      systemOverlayStyle: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AppColors.disabled,
        disabledForegroundColor: AppColors.disabledText,
        minimumSize: const Size(64, 48),
        padding: buttonPadding,
        shape: buttonShape,
        textStyle: buttonText,
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        backgroundColor: Colors.white,
        minimumSize: const Size(64, 48),
        padding: buttonPadding,
        shape: buttonShape,
        side: const BorderSide(color: Color(0xFFB9CBF3), width: 1.5),
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: AppColors.primary, textStyle: buttonText, shape: buttonShape),
    ),
    iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(foregroundColor: AppColors.text)),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: textTheme.bodyMedium!.copyWith(color: AppColors.textSecondary),
      labelStyle: textTheme.bodyMedium!.copyWith(color: AppColors.textSecondary),
      floatingLabelStyle: textTheme.bodyMedium!.copyWith(color: AppColors.primary),
      prefixIconColor: AppColors.textSecondary,
      suffixIconColor: AppColors.textSecondary,
      border: OutlineInputBorder(borderRadius: AppRadius.field, borderSide: const BorderSide(color: AppColors.divider)),
      enabledBorder: OutlineInputBorder(borderRadius: AppRadius.field, borderSide: const BorderSide(color: AppColors.divider)),
      focusedBorder: OutlineInputBorder(borderRadius: AppRadius.field, borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
      errorBorder: OutlineInputBorder(borderRadius: AppRadius.field, borderSide: const BorderSide(color: AppColors.error)),
      focusedErrorBorder: OutlineInputBorder(borderRadius: AppRadius.field, borderSide: const BorderSide(color: AppColors.error, width: 1.5)),
      errorStyle: textTheme.bodySmall!.copyWith(color: AppColors.error),
    ),
    cardTheme: CardThemeData(
      color: AppColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.card),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: AppColors.lightBlue,
      disabledColor: AppColors.disabled,
      side: const BorderSide(color: AppColors.divider),
      shape: const StadiumBorder(),
      labelStyle: textTheme.labelMedium!.copyWith(fontWeight: FontWeight.w500),
      secondaryLabelStyle: textTheme.labelMedium!.copyWith(color: AppColors.primary),
      checkmarkColor: AppColors.primary,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.lightBlue,
      elevation: 0,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith((s) => textTheme.labelSmall!.copyWith(
            fontSize: 11,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
            color: s.contains(WidgetState.selected) ? AppColors.primary : const Color(0xFF8A93A8),
          )),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
            size: 23,
            color: s.contains(WidgetState.selected) ? AppColors.primary : const Color(0xFF8A93A8),
          )),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: Colors.white,
      indicatorColor: AppColors.lightBlue,
      selectedIconTheme: const IconThemeData(color: AppColors.primary),
      unselectedIconTheme: const IconThemeData(color: Color(0xFF8A93A8)),
      selectedLabelTextStyle: textTheme.labelMedium!.copyWith(color: AppColors.primary),
      unselectedLabelTextStyle: textTheme.labelMedium!.copyWith(color: AppColors.textSecondary),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 6,
      shadowColor: const Color(0x3314264B),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: textTheme.bodyMedium!.copyWith(fontWeight: FontWeight.w500),
      labelTextStyle: WidgetStatePropertyAll(textTheme.bodyMedium!.copyWith(fontWeight: FontWeight.w500)),
      position: PopupMenuPosition.under,
    ),
    menuTheme: MenuThemeData(style: MenuStyle(backgroundColor: const WidgetStatePropertyAll(Colors.white), shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))))),
    drawerTheme: const DrawerThemeData(backgroundColor: Colors.white, surfaceTintColor: Colors.transparent),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: textTheme.titleLarge,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.navy,
      contentTextStyle: textTheme.bodyMedium!.copyWith(color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: AppRadius.button),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.divider, thickness: 1, space: 1),
    listTileTheme: ListTileThemeData(
      iconColor: AppColors.primary,
      titleTextStyle: textTheme.bodyMedium!.copyWith(fontWeight: FontWeight.w600),
      subtitleTextStyle: textTheme.bodySmall,
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: AppColors.navy,
      unselectedLabelColor: AppColors.textSecondary,
      indicatorColor: AppColors.primary,
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: AppColors.divider,
      labelStyle: textTheme.labelLarge,
      unselectedLabelStyle: textTheme.labelLarge!.copyWith(fontWeight: FontWeight.w500),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.primary, linearTrackColor: AppColors.lightBlue),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : null),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.primary : null),
    ),
    radioTheme: RadioThemeData(fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.primary : AppColors.textSecondary)),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.primary : null),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      elevation: 2,
    ),
  );
}
