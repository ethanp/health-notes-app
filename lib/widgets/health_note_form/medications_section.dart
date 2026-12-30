import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:health/models/drug_dose.dart';
import 'package:health/models/drug_name.dart';
import 'package:health/ui/note_entry_kind.dart';
import 'package:health/utils/whole_number_or_trimmed_decimal.dart';
import 'package:health/widgets/health_note_form/folding_note_field.dart';
import 'package:health/widgets/health_note_form/form_controllers.dart';
import 'package:health/widgets/medication_suggestion_chips.dart';
import 'package:health/widgets/note_summary_rows.dart';

class const MedicationsSection({
  required final bool isEditable,
  required final List<DrugDose> drugDoses,
  required final Map<int, DrugDoseControllers> controllers,
  required final Function(int) onRemove,
  required final Function(
    int, {
    DrugName? name,
    double? dosage,
    String? unit,
    String? note,
  })
  onUpdate,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return EPanel(title: 'Medications', child: _content());
  }

  Widget _content() {
    if (!isEditable) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: drugDoses.mapL((dose) => MedicationSummaryRow(dose: dose)),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, dose) in drugDoses.indexed) ...[
          if (index > 0) const Divider(height: ELayout.spaceLg),
          ELayout.vSpace.sm,
          _editableItem(index, dose, controllers[index]!),
        ],
      ],
    );
  }

  Widget _editableItem(
    int index,
    DrugDose dose,
    DrugDoseControllers doseControllers,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: doseControllers.name,
          style: EText.body.medium,
          decoration: NoteEntryKind.medication.sunkenFieldDecoration(
            label: 'Name',
            hint: 'Medication',
            suffixIcon: IconButton(
              tooltip: 'Remove medication',
              onPressed: () => onRemove(index),
              icon: const Icon(Icons.delete_outline, color: EColors.danger),
            ),
          ),
          onChanged: (value) => onUpdate(index, name: DrugName(value)),
        ),
        ELayout.vSpace.md,
        FoldingNoteField(
          controller: doseControllers.note,
          onChanged: (value) => onUpdate(index, note: value),
          minLines: 2,
          decoration: NoteEntryKind.medication.sunkenFieldDecoration(
            label: 'Note',
            hint: 'Optional',
          ),
          builder: (noteField, startWriting) => Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: doseControllers.dosage,
                      style: EText.body.medium,
                      keyboardType: TextInputType.number,
                      decoration: NoteEntryKind.medication
                          .sunkenFieldDecoration(label: 'Dose', hint: '0'),
                      onChanged: (value) {
                        final dosage = double.tryParse(value) ?? 0.0;
                        onUpdate(index, dosage: dosage);
                      },
                    ),
                  ),
                  ELayout.hSpace.sm,
                  SizedBox(
                    width: 96,
                    child: TextField(
                      controller: doseControllers.unit,
                      style: EText.body.medium,
                      decoration: NoteEntryKind.medication
                          .sunkenFieldDecoration(label: 'Unit'),
                      onChanged: (value) => onUpdate(index, unit: value),
                    ),
                  ),
                  if (noteField == null)
                    NoteEntryKind.medication.addNoteButton(
                      onPressed: startWriting,
                    ),
                ],
              ),
              if (noteField != null) ...[ELayout.vSpace.md, noteField],
            ],
          ),
        ),
        MedicationDoseSuggestionChips(
          typedName: dose.name.display,
          onDoseSelected: (recommendation) =>
              _fillDoseFromRecommendation(index, recommendation),
        ),
      ],
    );
  }

  void _fillDoseFromRecommendation(int index, DrugDose recommendation) {
    onUpdate(
      index,
      name: recommendation.name,
      dosage: recommendation.dosage,
      unit: recommendation.unit,
    );
    controllers[index]?.name.text = recommendation.name.display;
    controllers[index]?.dosage.text =
        recommendation.dosage.wholeNumberOrTrimmedDecimal;
    controllers[index]?.unit.text = recommendation.unit;
  }
}
