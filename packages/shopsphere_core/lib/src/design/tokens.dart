import 'package:flutter/material.dart';

/// ShopSphere "Premium Minimal" design tokens. Every colour, radius and spacing value in the
/// three apps comes from here so the brand stays identical across screens.
abstract final class AppColors {
  static const primary = Color(0xFF2457D6);
  static const primaryPressed = Color(0xFF1C46B3);
  static const navy = Color(0xFF14264B);
  static const secondary = Color(0xFF426DB8);
  static const lightBlue = Color(0xFFEAF0FC);
  static const background = Color(0xFFF7F8FC);
  static const card = Color(0xFFFFFFFF);
  static const imageTile = Color(0xFFF1F4FA);
  static const text = Color(0xFF172033);
  static const textSecondary = Color(0xFF778197);
  static const divider = Color(0xFFE8EBF2);
  static const disabled = Color(0xFFE6E9F0);
  static const disabledText = Color(0xFFA3AABA);

  static const success = Color(0xFF249B68);
  static const successTint = Color(0xFFE5F5EE);
  static const error = Color(0xFFDC4545);
  static const errorTint = Color(0xFFFCEBEB);
  static const warning = Color(0xFFF2A43A);
  static const warningTint = Color(0xFFFEF2E1);
  static const warningInk = Color(0xFFB86E0E);
}

abstract final class AppRadius {
  static const sm = 10.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const pill = 999.0;
  static BorderRadius get card => BorderRadius.circular(lg);
  static BorderRadius get button => BorderRadius.circular(md);
  static BorderRadius get field => BorderRadius.circular(14);
}

abstract final class AppSpace {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const xxl = 28.0;
  static const page = EdgeInsets.symmetric(horizontal: 16);
}

abstract final class AppShadows {
  static const soft = [
    BoxShadow(color: Color(0x0A14264B), blurRadius: 2, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x1414264B), blurRadius: 18, spreadRadius: -8, offset: Offset(0, 6)),
  ];
}

/// Semantic tones for badges and status chips.
enum Tone { info, success, warning, error, neutral }

extension ToneColors on Tone {
  Color get background => switch (this) {
        Tone.info => AppColors.lightBlue,
        Tone.success => AppColors.successTint,
        Tone.warning => AppColors.warningTint,
        Tone.error => AppColors.errorTint,
        Tone.neutral => const Color(0xFFF0F2F7),
      };
  Color get foreground => switch (this) {
        Tone.info => AppColors.primary,
        Tone.success => AppColors.success,
        Tone.warning => AppColors.warningInk,
        Tone.error => AppColors.error,
        Tone.neutral => AppColors.textSecondary,
      };
}
