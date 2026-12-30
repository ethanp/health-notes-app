import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The three kinds of entry a health note collects, as the add tiles show them.
enum NoteEntryKind({required final Color color, required final IconData icon}) {
  symptom(color: EColors.danger, icon: Icons.sick_outlined),
  medication(color: EColors.success, icon: Icons.medication_outlined),
  tool(color: EColors.pending, icon: Icons.handyman_outlined);

  /// The caps label of a field or control belonging to this kind of entry.
  TextStyle get fieldLabelStyle => EText.frameTitle.copyWith(color: color);

  /// Opens the free-text note of an entry of this kind, which has none yet.
  Widget addNoteButton({required VoidCallback onPressed}) => TextButton.icon(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      foregroundColor: color,
      padding: const EdgeInsets.symmetric(horizontal: ELayout.spaceSm),
    ),
    icon: const Icon(Icons.edit_note, size: 18),
    label: const Text('Note'),
  );

  /// A field of an entry of this kind: a sunken well outlined in the kind's
  /// color, with [label] set into the top line as a titled panel sets its own.
  InputDecoration sunkenFieldDecoration({
    required String label,
    String? hint,
    Widget? suffixIcon,
  }) {
    OutlineInputBorder outline(double alpha) => OutlineInputBorder(
      borderRadius: ELayout.borderRadiusMd,
      borderSide: BorderSide(color: color.withValues(alpha: alpha)),
    );
    return InputDecoration(
      labelText: label.toUpperCase(),
      floatingLabelBehavior: FloatingLabelBehavior.always,
      floatingLabelStyle: fieldLabelStyle,
      hintText: hint,
      hintStyle: EText.body.medium.muted,
      filled: true,
      fillColor: EColors.surfaceInset.withValues(alpha: 0.55),
      contentPadding: const EdgeInsets.all(ELayout.spaceMd),
      suffixIcon: suffixIcon,
      border: outline(0.35),
      enabledBorder: outline(0.35),
      disabledBorder: outline(0.14),
      focusedBorder: outline(1),
    );
  }
}
