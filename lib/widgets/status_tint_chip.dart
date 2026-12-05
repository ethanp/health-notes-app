import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:health/theme/app_theme.dart';

class const StatusTintChip({
  required final String text,
  required final Color color,
  final IconData? icon,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return EDitheredDecoratedBox(
      padding: const EdgeInsets.symmetric(
        horizontal: ELayout.spaceLg,
        vertical: ELayout.spaceSm,
      ),
      decoration: AppComponents.tintedDecoration(color),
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
