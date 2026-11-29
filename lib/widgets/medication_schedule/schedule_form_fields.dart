import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';

abstract final class ScheduleFormFields() {
  static InputDecoration decoration({String? hint}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: EText.body.medium.muted,
      filled: true,
      fillColor: EColors.surface,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: ELayout.spaceLg,
        vertical: ELayout.spaceSm,
      ),
      border: OutlineInputBorder(
        borderRadius: ELayout.borderRadiusSm,
        borderSide: const BorderSide(color: EColors.surfaceRaised),
      ),
    );
  }

  static Widget labeled({
    required String label,
    required TextEditingController controller,
    String? hint,
    required ValueChanged<String> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: EText.label.medium),
        ELayout.vSpace.sm,
        TextField(
          controller: controller,
          style: EText.body.medium,
          decoration: decoration(hint: hint),
          onChanged: onChanged,
        ),
      ],
    );
  }
}
