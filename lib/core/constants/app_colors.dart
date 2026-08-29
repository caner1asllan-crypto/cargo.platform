import 'package:flutter/material.dart';

/// The controlled CarGo colour palette.
///
/// Emerald is intentionally an accent. Prefer [primary] for structure and
/// [accent] for primary actions, availability, success and verified states.
abstract final class AppColors {
  static const Color primary = Color(0xFF0B1F2A);
  static const Color accent = Color(0xFF18B981);
  static const Color accentLight = Color(0xFFDDF7ED);
  static const Color background = Color(0xFFF6F8FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF13232E);
  // Keeps normal-size supporting copy above 4.5:1 on every light surface.
  static const Color textSecondary = Color(0xFF5F6F78);
  static const Color error = Color(0xFFDC4C4C);
  static const Color warning = Color(0xFFD99A31);

  // Supporting neutrals are used only for hierarchy, borders and state layers.
  static const Color border = Color(0xFFE1E7EA);
  static const Color divider = Color(0xFFEBEFF1);
  static const Color surfaceMuted = Color(0xFFEEF2F4);
  static const Color disabled = Color(0xFFAAB5BB);
  static const Color onAccent = Color(0xFF06271D);
  static const Color info = Color(0xFF317A9B);

  static const Color primaryPressed = Color(0xFF07171F);
  static const Color accentPressed = Color(0xFF10986A);
  static const Color errorLight = Color(0xFFFFE9E9);
  static const Color warningLight = Color(0xFFFFF2DA);
  static const Color infoLight = Color(0xFFE7F4FA);

  static const Color scrim = Color(0x990B1F2A);
  static const Color shadow = Color(0x1A0B1F2A);
}
