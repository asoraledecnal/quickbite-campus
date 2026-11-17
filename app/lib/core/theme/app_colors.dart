import 'package:material_ui/material_ui.dart';

/// Color tokens. Source of truth: docs/design-system.md (QuickBite orange theme).
abstract final class AppColors {
  /// Logo orange. Logo and large shapes only: white text on it is 3.56:1.
  static const brand = Color(0xFFEA580C);
  static const brandLight = Color(0xFFFB923C);

  /// Buttons, links, headers with white text (5.18:1).
  static const primary = Color(0xFFC2410C);
  static const primaryDark = Color(0xFF9A3412);
  static const primarySoft = Color(0xFFFFF1E8);
  static const accent = Color(0xFFF5B800); // BatStateU gold, Ready badge
  static const navy = Color(0xFF1E293B); // logo clock badge, vendor header
  static const cream = Color(0xFFFFF7ED);
  static const background = Color(0xFFF7F5F3);
  static const surface = Color(0xFFFFFFFF);
  static const border = Color(0xFFE6E1DE);
  static const text = Color(0xFF1F1A1A);
  static const textMuted = Color(0xFF5E5654);
  static const success = Color(0xFF1B7A43);
  static const successSoft = Color(0xFFE8F4EC);
  static const warning = Color(0xFF7A5300);
  static const warningSoft = Color(0xFFFFF4D6);
  static const disabled = Color(0xFF4B4544);
  static const disabledSoft = Color(0xFFECE9E7);

  /// Soft tile colors behind dish and stall icons.
  static const tiles = [
    Color(0xFFF6E1D3),
    Color(0xFFF4EBD0),
    Color(0xFFE5EEDD),
    Color(0xFFE9E2F0),
    Color(0xFFDDE9F0),
  ];
}

abstract final class AppSpace {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}

abstract final class AppRadius {
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 20.0;
}
