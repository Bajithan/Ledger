import 'package:material_ui/material_ui.dart';

/// Typography scale matching the bundled Open Sans, Outfit, and Geist Mono fonts.
@immutable
class AppTypography extends ThemeExtension<AppTypography> {
  const AppTypography({
    required this.headlineLgMobile,
    required this.headlineMd,
    required this.titleMd,
    required this.bodyLg,
    required this.bodyMd,
    required this.labelLg,
    required this.labelMd,
    required this.labelSm,
    required this.monoLg,
    required this.monoMd,
    required this.monoLabelLg,
    required this.monoLabelMd,
  });

  final TextStyle headlineLgMobile;
  final TextStyle headlineMd;
  final TextStyle titleMd;
  final TextStyle bodyLg;
  final TextStyle bodyMd;
  final TextStyle labelLg;
  final TextStyle labelMd;
  final TextStyle labelSm;
  final TextStyle monoLg;
  final TextStyle monoMd;
  final TextStyle monoLabelLg;
  final TextStyle monoLabelMd;

  static const _tabular = [FontFeature.tabularFigures()];

  factory AppTypography.fromColor(Color onSurface) {
    return AppTypography(
      headlineLgMobile: TextStyle(
        fontFamily: 'Open Sans',
        fontSize: 24,
        height: 30 / 24,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        color: onSurface,
      ),
      headlineMd: TextStyle(
        fontFamily: 'Open Sans',
        fontSize: 20,
        height: 26 / 20,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
        color: onSurface,
      ),
      titleMd: TextStyle(
        fontFamily: 'Outfit',
        fontSize: 16,
        height: 22 / 16,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
        color: onSurface,
      ),
      bodyLg: TextStyle(
        fontFamily: 'Outfit',
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w400,
        letterSpacing: 0,
        color: onSurface,
      ),
      bodyMd: TextStyle(
        fontFamily: 'Outfit',
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.1,
        color: onSurface,
      ),
      labelLg: TextStyle(
        fontFamily: 'Outfit',
        fontSize: 15,
        height: 20 / 15,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        color: onSurface,
      ),
      labelMd: TextStyle(
        fontFamily: 'Outfit',
        fontSize: 13,
        height: 18 / 13,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.2,
        color: onSurface,
      ),
      labelSm: TextStyle(
        fontFamily: 'Outfit',
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.2,
        color: onSurface,
      ),
      monoLg: TextStyle(
        fontFamily: 'Geist Mono',
        fontSize: 28,
        height: 34 / 28,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.5,
        fontFeatures: _tabular,
        color: onSurface,
      ),
      monoMd: TextStyle(
        fontFamily: 'Geist Mono',
        fontSize: 16,
        height: 22 / 16,
        fontWeight: FontWeight.w500,
        letterSpacing: 0,
        fontFeatures: _tabular,
        color: onSurface,
      ),
      monoLabelLg: TextStyle(
        fontFamily: 'Geist Mono',
        fontSize: 15,
        height: 20 / 15,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        fontFeatures: _tabular,
        color: onSurface,
      ),
      monoLabelMd: TextStyle(
        fontFamily: 'Geist Mono',
        fontSize: 13,
        height: 18 / 13,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.2,
        fontFeatures: _tabular,
        color: onSurface,
      ),
    );
  }

  @override
  AppTypography copyWith({
    TextStyle? headlineLgMobile,
    TextStyle? headlineMd,
    TextStyle? titleMd,
    TextStyle? bodyLg,
    TextStyle? bodyMd,
    TextStyle? labelLg,
    TextStyle? labelMd,
    TextStyle? labelSm,
    TextStyle? monoLg,
    TextStyle? monoMd,
    TextStyle? monoLabelLg,
    TextStyle? monoLabelMd,
  }) {
    return AppTypography(
      headlineLgMobile: headlineLgMobile ?? this.headlineLgMobile,
      headlineMd: headlineMd ?? this.headlineMd,
      titleMd: titleMd ?? this.titleMd,
      bodyLg: bodyLg ?? this.bodyLg,
      bodyMd: bodyMd ?? this.bodyMd,
      labelLg: labelLg ?? this.labelLg,
      labelMd: labelMd ?? this.labelMd,
      labelSm: labelSm ?? this.labelSm,
      monoLg: monoLg ?? this.monoLg,
      monoMd: monoMd ?? this.monoMd,
      monoLabelLg: monoLabelLg ?? this.monoLabelLg,
      monoLabelMd: monoLabelMd ?? this.monoLabelMd,
    );
  }

  @override
  AppTypography lerp(covariant AppTypography? other, double t) {
    if (other is! AppTypography) return this;
    return AppTypography(
      headlineLgMobile:
          TextStyle.lerp(headlineLgMobile, other.headlineLgMobile, t)!,
      headlineMd: TextStyle.lerp(headlineMd, other.headlineMd, t)!,
      titleMd: TextStyle.lerp(titleMd, other.titleMd, t)!,
      bodyLg: TextStyle.lerp(bodyLg, other.bodyLg, t)!,
      bodyMd: TextStyle.lerp(bodyMd, other.bodyMd, t)!,
      labelLg: TextStyle.lerp(labelLg, other.labelLg, t)!,
      labelMd: TextStyle.lerp(labelMd, other.labelMd, t)!,
      labelSm: TextStyle.lerp(labelSm, other.labelSm, t)!,
      monoLg: TextStyle.lerp(monoLg, other.monoLg, t)!,
      monoMd: TextStyle.lerp(monoMd, other.monoMd, t)!,
      monoLabelLg: TextStyle.lerp(monoLabelLg, other.monoLabelLg, t)!,
      monoLabelMd: TextStyle.lerp(monoLabelMd, other.monoLabelMd, t)!,
    );
  }
}

extension AppTypographyBuildContext on BuildContext {
  AppTypography get typo =>
      Theme.of(this).extension<AppTypography>() ??
      AppTypography.fromColor(const Color(0xFF241916));
}
