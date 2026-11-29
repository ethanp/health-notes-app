import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';

class AppComponents() {
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [EColors.accent, EColors.accentGlow],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [EColors.backgroundLift, EColors.surface],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient elevatedGradient = LinearGradient(
    colors: [EColors.surface, EColors.surfaceRaised],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static List<BoxShadow> _shadow({
    required double alpha,
    required double blurRadius,
    required double dy,
  }) => [
    BoxShadow(
      color: Colors.black.withValues(alpha: alpha),
      blurRadius: blurRadius,
      offset: Offset(0, dy),
    ),
  ];

  static List<BoxShadow> get subtleShadow =>
      _shadow(alpha: 0.1, blurRadius: 8, dy: 2);

  static List<BoxShadow> get mediumShadow =>
      _shadow(alpha: 0.15, blurRadius: 12, dy: 4);

  static List<BoxShadow> get strongShadow =>
      _shadow(alpha: 0.2, blurRadius: 16, dy: 6);

  static BoxDecoration _surface({
    Gradient? gradient,
    Color? color,
    double radius = ELayout.radiusMd,
    BoxBorder? border,
    List<BoxShadow>? boxShadow,
  }) => BoxDecoration(
    gradient: gradient,
    image: gradient == null ? null : EGrain.image,
    color: color,
    borderRadius: BorderRadius.circular(radius),
    border: border,
    boxShadow: boxShadow,
  );

  static LinearGradient _tintGradient(Color color) => LinearGradient(
    colors: [color.withValues(alpha: 0.1), color.withValues(alpha: 0.05)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static BoxDecoration tintedDecoration(
    Color color, {
    double radius = ELayout.radiusMd,
  }) => _surface(
    gradient: _tintGradient(color),
    radius: radius,
    border: Border.all(color: color.withValues(alpha: 0.2), width: 1),
  );

  static BoxDecoration tintedSolidDecoration(
    Color color, {
    double radius = ELayout.radiusMd,
    double borderWidth = 1,
  }) => _surface(
    color: color.withValues(alpha: 0.15),
    radius: radius,
    border: borderWidth > 0
        ? Border.all(color: color.withValues(alpha: 0.3), width: borderWidth)
        : null,
  );

  static BoxDecoration get primaryCard => _surface(
    gradient: cardGradient,
    border: Border.all(color: EColors.border, width: 0.25),
    boxShadow: subtleShadow,
  );

  static BoxDecoration get elevatedCard =>
      _surface(gradient: elevatedGradient, boxShadow: mediumShadow);

  static BoxDecoration get primaryButton =>
      _surface(gradient: primaryGradient, boxShadow: subtleShadow);

  static BoxDecoration get secondaryButton => _surface(
    color: EColors.surface,
    border: Border.all(color: EColors.accent.withValues(alpha: 0.3), width: 1),
    boxShadow: subtleShadow,
  );

  static BoxDecoration get inputField => _surface(
    color: EColors.surface,
    border: Border.all(color: EColors.surfaceRaised, width: 1),
    boxShadow: subtleShadow,
  );

  static BoxDecoration get searchField => _surface(
    color: EColors.surface,
    radius: ELayout.radiusLg,
    border: Border.all(color: EColors.surfaceRaised, width: 1),
    boxShadow: subtleShadow,
  );

  static BoxDecoration get filterChip =>
      tintedDecoration(EColors.accent, radius: ELayout.radiusLg);

  static BoxDecoration get activeFilterChip => _surface(
    gradient: primaryGradient,
    radius: ELayout.radiusLg,
    boxShadow: subtleShadow,
  );

  static BoxDecoration get statusCard => tintedDecoration(EColors.success);

  static BoxDecoration get primaryCardWithBorder => _surface(
    gradient: cardGradient,
    border: Border.all(color: EColors.textSecondary.withValues(alpha: 0.1)),
    boxShadow: subtleShadow,
  );
}
