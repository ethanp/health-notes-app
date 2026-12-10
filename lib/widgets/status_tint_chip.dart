import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:health/theme/app_theme.dart';

class const StatusTintChip({
  required final String text,
  required final Color color,
  final IconData? icon,
  final bool isCompact = false,
}) extends StatelessWidget {
  static const double _compactHorizontalPadding = 9;
  static const double _compactVerticalPadding = 3;
  static const double _compactRadius = 6;
  static const double _borderAllowance = 2;

  /// Width of a compact chip showing [text], for aligning rows of chips.
  static double compactWidthIn(BuildContext context, String text) =>
      text.laidOutWidthIn(context, EText.label.small) +
      2 * _compactHorizontalPadding +
      _borderAllowance;

  @override
  Widget build(BuildContext context) {
    return EDitheredDecoratedBox(
      padding: isCompact
          ? const EdgeInsets.symmetric(
              horizontal: _compactHorizontalPadding,
              vertical: _compactVerticalPadding,
            )
          : const EdgeInsets.symmetric(
              horizontal: ELayout.spaceLg,
              vertical: ELayout.spaceSm,
            ),
      decoration: AppComponents.tintedDecoration(
        color,
        radius: isCompact ? _compactRadius : ELayout.radiusMd,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: color, size: 16),
            ELayout.hSpace.sm,
          ],
          Text(text, style: EText.label.small.copyWith(color: color)),
        ],
      ),
    );
  }
}
