import 'package:flutter/widgets.dart';

/// A compact 4-point spacing system with 16/20/24 as the main layout rhythm.
abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 40;
  static const double huge = 48;

  static const EdgeInsets screen = EdgeInsets.symmetric(horizontal: lg);
  static const EdgeInsets card = EdgeInsets.all(md);
  static const EdgeInsets cardComfortable = EdgeInsets.all(lg);
  static const EdgeInsets sheet = EdgeInsets.fromLTRB(lg, xs, lg, xl);
}

/// CarGo shape tokens. Large radii are reserved for sheets and hero surfaces.
abstract final class AppRadius {
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double pill = 999;

  static const BorderRadius card = BorderRadius.all(Radius.circular(md));
  static const BorderRadius cardLarge = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius sheet = BorderRadius.vertical(
    top: Radius.circular(xl),
  );
}

/// Shared component sizes preserve accessibility and visual consistency.
abstract final class AppSizes {
  static const double minTouchTarget = 48;
  static const double buttonHeight = 54;
  static const double compactButtonHeight = 48;
  static const double iconButton = 48;
  static const double bottomSheetHandleWidth = 40;
  static const double bottomSheetHandleHeight = 4;
}
