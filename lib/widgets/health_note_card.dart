import 'dart:math' as math;

import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:health/models/health_note.dart';
import 'package:health/utils/health_date_format.dart';
import 'package:health/widgets/app_filter_chip.dart';
import 'package:health/widgets/note_line_item.dart';
import 'package:health/widgets/note_summary_rows.dart';
import 'package:health/widgets/status_tint_chip.dart';

/// Health note card for displaying in lists
class const HealthNoteCard({
  required final HealthNote note,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final List<NoteLineItem>? lineItems = NoteLineItem.listForOneLine(note);
    return ECard(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(
        horizontal: ELayout.spaceMd,
        vertical: ELayout.spaceSm,
      ),
      onActivated: onTap,
      child: lineItems == null
          ? _timeAboveContent(context)
          : LayoutBuilder(
              builder: (context, constraints) {
                if (!_fitsOneLine(context, lineItems, constraints.maxWidth)) {
                  return _timeAboveContent(context);
                }
                return _timeBesideItems(lineItems);
              },
            ),
    );
  }

  Widget _timeAboveContent(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(),
        if (_hasContent()) ...[
          const SizedBox(height: 4),
          _buildContent(context),
        ],
      ],
    );
  }

  /// A lone item always gets the line (its name ellipsizes when long); several
  /// items share it only when all of them fit unabridged.
  bool _fitsOneLine(
    BuildContext context,
    List<NoteLineItem> lineItems,
    double availableWidth,
  ) {
    if (lineItems.length == 1) return true;
    final double itemsWidth =
        availableWidth - _accentMarkWidth - _timeColumnWidth;
    final double neededWidth =
        lineItems.fold(0.0, (total, item) => total + item.widthIn(context)) +
        _gapBetweenItems * (lineItems.length - 1);
    return neededWidth <= itemsWidth;
  }

  static const double _accentMarkWidth = 3 + ELayout.spaceSm;
  static const double _timeColumnWidth = 94;
  static const double _gapBetweenItems = ELayout.spaceMd;

  Widget _timeBesideItems(List<NoteLineItem> lineItems) {
    return Row(
      children: [
        _accentMark(lineItems.first.accentColor),
        SizedBox(
          width: _timeColumnWidth,
          child: Text(
            note.dateTime.hourMinuteAmPm,
            style: EText.body.small.muted,
          ),
        ),
        Expanded(
          child: Row(
            children: [
              for (final (index, item) in lineItems.indexed) ...[
                if (index > 0) const SizedBox(width: _gapBetweenItems),
                if (lineItems.length == 1)
                  Flexible(child: item.build())
                else
                  item.build(),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// A faint stripe echoing the left accent of the item rows in taller notes.
  Widget _accentMark(Color accentColor) {
    return Container(
      width: 3,
      height: 16,
      margin: const EdgeInsets.only(right: ELayout.spaceSm),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  Widget _buildHeader() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(note.dateTime.hourMinuteAmPm, style: EText.body.small.muted),
    );
  }

  bool _hasContent() {
    return note.hasSymptoms ||
        note.drugDoses.isNotEmpty ||
        note.appliedTools.isNotEmpty ||
        note.notes.isNotEmpty;
  }

  /// Rows with a badge share one title width, the widest title among them, so
  /// their badges line up in a column right after the longest title.
  Widget _buildContent(BuildContext context) {
    final List<SymptomSummaryRow> badgedSymptomRows = note.validSymptoms
        .where((symptom) => symptom.severityLevel > 0)
        .mapL((symptom) => SymptomSummaryRow(symptom: symptom));
    final List<MedicationSummaryRow> badgedMedicationRows = note.validDrugDoses
        .where((dose) => dose.dosage > 0)
        .mapL((dose) => MedicationSummaryRow(dose: dose));
    final double widestBadgedTitle = [
      ...badgedSymptomRows.map((row) => row.titleWidthIn(context)),
      ...badgedMedicationRows.map((row) => row.titleWidthIn(context)),
    ].fold(0.0, math.max);
    final double widestBadge = [
      ...note.validSymptoms
          .where((symptom) => symptom.severityLevel > 0)
          .map(
            (symptom) => StatusTintChip.compactWidthIn(
              context,
              '${symptom.severityLevel}',
            ),
          ),
      ...note.validDrugDoses
          .where((dose) => dose.dosage > 0)
          .map(
            (dose) =>
                StatusTintChip.compactWidthIn(context, dose.displayDosage),
          ),
    ].fold(0.0, math.max);
    final double? badgeAlignedTitleWidth = widestBadgedTitle > 0
        ? widestBadgedTitle
        : null;
    final double? badgeColumnWidth = widestBadge > 0 ? widestBadge : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...note.validSymptoms.mapL(
          (symptom) => SymptomSummaryRow(
            symptom: symptom,
            badgeAlignedTitleWidth: badgeAlignedTitleWidth,
            badgeColumnWidth: badgeColumnWidth,
          ),
        ),
        ...note.validDrugDoses.mapL(
          (dose) => MedicationSummaryRow(
            dose: dose,
            badgeAlignedTitleWidth: badgeAlignedTitleWidth,
            badgeColumnWidth: badgeColumnWidth,
          ),
        ),
        ...note.appliedTools.mapL(
          (tool) => AppliedToolSummaryRow(appliedTool: tool),
        ),
        if (note.notes.isNotEmpty) _buildGeneralNotes(),
      ],
    );
  }

  Widget _buildGeneralNotes() {
    return Text(
      note.notes,
      style: EText.body.small,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// Filter chip for note filtering
class const FilterChip({
  required final String label,
  required final bool isActive,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AppFilterChip(label: label, isActive: isActive, onTap: onTap);
  }
}
