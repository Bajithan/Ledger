import 'package:material_ui/material_ui.dart';

/// Design tokens for radii, spacing, and motion matching the Ledger spec.
abstract final class AppTokens {
  // Radii
  static const double radiusSm = 8;
  static const double radiusMd = 14;
  static const double radiusLg = 20;
  static const double radiusXl = 24;
  static const double radiusFull = 9999;

  // Spacing
  static const double gutterXs = 4;
  static const double gutterSm = 8;
  static const double gutterMd = 16;
  static const double gutterLg = 24;
  static const double gutterXl = 32;
  static const double pageMargin = 24;

  // Motion
  static const Duration stateChangeDuration = Duration(milliseconds: 120);
  static const Curve stateChangeCurve = Curves.easeOut;

  static const Duration surfaceEnterDuration = Duration(milliseconds: 240);
  static const Curve surfaceEnterCurve = Cubic(0.2, 0.0, 0.0, 1.0);

  static const Duration surfaceExitDuration = Duration(milliseconds: 160);
  static const Curve surfaceExitCurve = Cubic(0.3, 0.0, 1.0, 1.0);
}
