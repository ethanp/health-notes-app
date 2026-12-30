import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:health/widgets/health_note_form/folding_note_field.dart';

/// The free-text notes: a titled panel to read, and to write straight into.
///
/// While there is nothing written and no one is writing, an editable section
/// takes a single line, which opens the panel with the keyboard when tapped.
class const GeneralNotesSection({
  required final bool isEditable,
  final TextEditingController? notesController,
  final ValueChanged<String>? onNotesChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (!isEditable) {
      return _panel(Text(notesController!.text, style: EText.body.medium));
    }
    return FoldingNoteField(
      controller: notesController!,
      onChanged: onNotesChanged,
      minLines: 4,
      decoration: InputDecoration(
        hintText: 'How are you feeling?',
        hintStyle: EText.body.medium.muted,
        filled: false,
        contentPadding: const EdgeInsets.symmetric(vertical: ELayout.spaceSm),
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
      ),
      builder: (noteField, startWriting) => noteField == null
          ? _buildOneLineInvitation(startWriting)
          : _panel(noteField),
    );
  }

  Widget _panel(Widget child) => EPanel(title: 'Notes', child: child);

  Widget _buildOneLineInvitation(VoidCallback startWriting) {
    return Material(
      type: MaterialType.transparency,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ESurface.outlineRadius),
        side: const BorderSide(
          color: EColors.border,
          width: ESurface.borderWidth,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: startWriting,
        child: Padding(
          padding: const EdgeInsets.all(ELayout.spaceMd),
          child: Row(
            children: [
              const Icon(Icons.edit_note, color: EColors.textMuted),
              ELayout.hSpace.sm,
              Text('NOTES', style: EText.frameTitle),
              ELayout.hSpace.md,
              Expanded(
                child: Text(
                  'How are you feeling?',
                  style: EText.body.medium.muted,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
