import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:health/models/applied_tool.dart';
import 'package:health/ui/note_entry_kind.dart';
import 'package:health/widgets/health_note_form/folding_note_field.dart';
import 'package:health/widgets/note_summary_rows.dart';

class const AppliedToolsSection({
  required final bool isEditable,
  required final List<AppliedTool> appliedTools,
  required final Map<int, TextEditingController> noteControllers,
  required final Function(int) onRemove,
  required final Function(int, String) onUpdateNote,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return EPanel(title: 'Applied tools', child: _content());
  }

  Widget _content() {
    if (!isEditable) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: appliedTools.mapL(
          (tool) => AppliedToolSummaryRow(appliedTool: tool),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, tool) in appliedTools.indexed) ...[
          if (index > 0) const Divider(height: ELayout.spaceLg),
          _editableItem(index, tool, noteControllers[index]!),
        ],
      ],
    );
  }

  Widget _editableItem(
    int index,
    AppliedTool tool,
    TextEditingController noteController,
  ) {
    return FoldingNoteField(
      controller: noteController,
      onChanged: (value) => onUpdateNote(index, value),
      minLines: 2,
      decoration: NoteEntryKind.tool.sunkenFieldDecoration(
        label: 'Note',
        hint: 'Optional',
      ),
      builder: (noteField, startWriting) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(tool.toolName, style: EText.cardTitle)),
              if (noteField == null)
                NoteEntryKind.tool.addNoteButton(onPressed: startWriting),
              IconButton(
                tooltip: 'Remove tool',
                onPressed: () => onRemove(index),
                icon: const Icon(Icons.delete_outline, color: EColors.danger),
              ),
            ],
          ),
          if (noteField != null) ...[ELayout.vSpace.sm, noteField],
        ],
      ),
    );
  }
}
