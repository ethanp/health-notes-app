import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:health/models/applied_tool.dart';
import 'package:health/models/drug_dose.dart';
import 'package:health/models/health_note.dart';
import 'package:health/models/symptom.dart';
import 'package:health/utils/symptom_severity.dart';
import 'package:health/widgets/status_tint_chip.dart';
import 'package:material_ui/material_ui.dart';

/// One medication, tool or plain symptom as a name with an optional badge,
/// tinted by its kind.
///
/// [identity] is equal for the same medication, tool or symptom whatever its
/// badge, so repeated logs of one thing can be recognized.
class const NoteLineItem({
  required final String identity,
  required final String label,
  required final Color accentColor,
  final String? badgeText,
}) {
  /// Every item of [note] as a one-line candidate, or null when the note has
  /// general notes or an item that needs more than a name and a badge (a
  /// symptom with a linked condition or details, a dose or tool with a note), which
  /// only the stacked layout can show.
  static List<NoteLineItem>? listForOneLine(HealthNote note) {
    if (note.notes.isNotEmpty) return null;
    if (note.validSymptoms.any(
      (symptom) =>
          symptom.hasLinkedCondition || symptom.additionalNotes.isNotEmpty,
    )) {
      return null;
    }
    if (note.validDrugDoses.any((dose) => dose.note.isNotEmpty)) return null;
    if (note.appliedTools.any((tool) => tool.note.isNotEmpty)) return null;
    final List<NoteLineItem> lineItems = [
      ...note.validSymptoms.mapL(NoteLineItem.fromSymptom),
      ...note.validDrugDoses.mapL(NoteLineItem.fromDrugDose),
      ...note.appliedTools.mapL(NoteLineItem.fromAppliedTool),
    ];
    return lineItems.isEmpty ? null : lineItems;
  }

  factory fromSymptom(Symptom symptom) {
    return NoteLineItem(
      identity: 'symptom:${symptom.majorComponent}|${symptom.minorComponent}',
      label: symptom.minorComponent.isEmpty
          ? symptom.majorComponent
          : '${symptom.majorComponent} — ${symptom.minorComponent}',
      badgeText: symptom.severityLevel > 0 ? '${symptom.severityLevel}' : null,
      accentColor: SymptomSeverity.hslGreenToRed(symptom.severityLevel),
    );
  }

  factory fromDrugDose(DrugDose dose) {
    return NoteLineItem(
      identity: 'drug:${dose.name.identity}',
      label: dose.displayName,
      badgeText: dose.dosage > 0 ? dose.displayDosage : null,
      accentColor: EColors.accentGlow,
    );
  }

  factory fromAppliedTool(AppliedTool tool) {
    return NoteLineItem(
      identity: 'tool:${tool.toolId}',
      label: tool.toolName,
      accentColor: EColors.warning,
    );
  }

  static const double _gapBeforeBadge = ELayout.spaceMd;

  TextStyle get _labelStyle => EText.body.medium.copyWith(
    fontWeight: FontWeight.w600,
    color: Color.lerp(EText.body.medium.color, accentColor, 0.3),
  );

  /// Width of the label and badge unabridged.
  double widthIn(BuildContext context) {
    final double labelWidth = label.laidOutWidthIn(context, _labelStyle);
    if (badgeText == null) return labelWidth;
    return labelWidth + _gapBeforeBadge + badgeWidthIn(context);
  }

  /// Width of the badge; 0 without one.
  double badgeWidthIn(BuildContext context) => badgeText == null
      ? 0
      : StatusTintChip.compactWidthIn(context, badgeText!);

  Widget buildTitle() => Text(
    label,
    style: _labelStyle,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
  );

  Widget buildBadge() =>
      StatusTintChip(text: badgeText!, color: accentColor, isCompact: true);

  Widget build() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: buildTitle()),
        if (badgeText != null) ...[
          const SizedBox(width: _gapBeforeBadge),
          buildBadge(),
        ],
      ],
    );
  }
}
