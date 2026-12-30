import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health/models/applied_tool.dart';
import 'package:health/models/drug_dose.dart';
import 'package:health/models/symptom.dart';
import 'package:health/screens/drug_trends_screen.dart';
import 'package:health/screens/symptom_trends_screen.dart';
import 'package:health/screens/tool_detail_screen.dart';
import 'package:health/utils/symptom_severity.dart';
import 'package:health/widgets/accent_border_card.dart';
import 'package:health/widgets/condition_badge.dart';
import 'package:health/widgets/status_tint_chip.dart';

/// Shared left-accent row for a single symptom, used in note lists and the
/// health note detail view.
///
/// In a stack of rows, [badgeAlignedTitleWidth] and [badgeColumnWidth] fix the
/// title and badge columns so the badges line up, each centered in the
/// column; see [titleWidthIn].
class const SymptomSummaryRow({
  required final Symptom symptom,
  final double? badgeAlignedTitleWidth,
  final double? badgeColumnWidth,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final severityColor = SymptomSeverity.hslGreenToRed(symptom.severityLevel);

    return AccentBorderCard(
      accentColor: severityColor,
      onTap: !symptom.hasMajorComponent
          ? null
          : () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    SymptomTrendsScreen(symptomName: symptom.majorComponent),
              ),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: SizedBox(
                  width: badgeAlignedTitleWidth,
                  child: _nameText(),
                ),
              ),
              if (symptom.severityLevel > 0) ...[
                ELayout.hSpace.md,
                _inBadgeColumn(
                  StatusTintChip(
                    text: '${symptom.severityLevel}',
                    color: severityColor,
                    isCompact: true,
                  ),
                ),
              ],
            ],
          ),
          if (symptom.hasLinkedCondition ||
              symptom.additionalNotes.isNotEmpty) ...[
            ELayout.vSpace.xs,
            Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (symptom.hasLinkedCondition)
                  ConditionBadge(conditionId: symptom.conditionId!),
                if (symptom.additionalNotes.isNotEmpty)
                  Text(
                    symptom.additionalNotes,
                    style: EText.body.small.secondary,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _inBadgeColumn(Widget badge) {
    if (badgeColumnWidth == null) return badge;
    return SizedBox(
      width: badgeColumnWidth,
      child: Center(child: badge),
    );
  }

  Widget _nameText() => Text.rich(_nameSpan());

  TextSpan _nameSpan() {
    return TextSpan(
      children: [
        TextSpan(
          text: symptom.hasMajorComponent
              ? symptom.majorComponent
              : 'Unnamed symptom',
          style: EText.body.medium.copyWith(fontWeight: FontWeight.w600),
        ),
        if (symptom.minorComponent.isNotEmpty)
          TextSpan(
            text: ' — ${symptom.minorComponent}',
            style: EText.body.small.secondary,
          ),
      ],
    );
  }

  /// Width of the name on one line at the user's text size.
  double titleWidthIn(BuildContext context) {
    final TextPainter namePainter = TextPainter(
      text: _nameSpan(),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    return namePainter.width;
  }
}

/// Shared left-accent row for a single medication dose.
///
/// In a stack of rows, [badgeAlignedTitleWidth] and [badgeColumnWidth] fix the
/// title and badge columns so the badges line up, each centered in the
/// column; see [titleWidthIn].
class const MedicationSummaryRow({
  required final DrugDose dose,
  final double? badgeAlignedTitleWidth,
  final double? badgeColumnWidth,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AccentBorderCard(
      accentColor: EColors.accentGlow,
      onTap: dose.name.isEmpty
          ? null
          : () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => DrugTrendsScreen(drugName: dose.name),
              ),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: SizedBox(
                  width: badgeAlignedTitleWidth,
                  child: Text(_title, style: _titleStyle),
                ),
              ),
              if (dose.dosage > 0) ...[
                ELayout.hSpace.md,
                _inBadgeColumn(
                  StatusTintChip(
                    text: dose.displayDosage,
                    color: EColors.accentGlow,
                    isCompact: true,
                  ),
                ),
              ],
            ],
          ),
          if (dose.note.isNotEmpty) ...[
            ELayout.vSpace.xs,
            Text(dose.note, style: EText.body.small.secondary),
          ],
        ],
      ),
    );
  }

  Widget _inBadgeColumn(Widget badge) {
    if (badgeColumnWidth == null) return badge;
    return SizedBox(
      width: badgeColumnWidth,
      child: Center(child: badge),
    );
  }

  String get _title => dose.whenCaption.isEmpty
      ? dose.displayName
      : '${dose.displayName} · ${dose.whenCaption}';

  TextStyle get _titleStyle =>
      EText.body.medium.copyWith(fontWeight: FontWeight.w600);

  /// Width of the title on one line at the user's text size.
  double titleWidthIn(BuildContext context) =>
      _title.laidOutWidthIn(context, _titleStyle);
}

/// Shared left-accent row for a single applied tool.
class const AppliedToolSummaryRow({required final AppliedTool appliedTool})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AccentBorderCard(
      accentColor: EColors.warning,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ToolDetailScreen(
            toolId: appliedTool.toolId,
            toolName: appliedTool.toolName,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            appliedTool.toolName,
            style: EText.body.medium.copyWith(fontWeight: FontWeight.w600),
          ),
          if (appliedTool.note.isNotEmpty) ...[
            ELayout.vSpace.xs,
            Text(appliedTool.note, style: EText.body.small.secondary),
          ],
        ],
      ),
    );
  }
}
