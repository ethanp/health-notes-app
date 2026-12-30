import 'package:material_ui/material_ui.dart';
import 'package:health/models/drug_dose.dart';
import 'package:health/models/symptom.dart';
import 'package:health/utils/whole_number_or_trimmed_decimal.dart';

class DrugDoseControllers(DrugDose dose) {
  final TextEditingController name = TextEditingController(
    text: dose.name.display,
  );
  final TextEditingController dosage = TextEditingController(
    text: dose.dosage == 0 ? '' : dose.dosage.wholeNumberOrTrimmedDecimal,
  );
  final TextEditingController unit = TextEditingController(text: dose.unit);
  final TextEditingController note = TextEditingController(text: dose.note);

  void dispose() {
    name.dispose();
    dosage.dispose();
    unit.dispose();
    note.dispose();
  }
}

class SymptomControllers(Symptom symptom) {
  final TextEditingController severity = TextEditingController(
    text: symptom.severityLevel.toString(),
  );
  final TextEditingController additionalNotes = TextEditingController(
    text: symptom.additionalNotes,
  );

  void dispose() {
    severity.dispose();
    additionalNotes.dispose();
  }
}
