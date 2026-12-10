import 'dart:math' as math;

import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:health/models/drug_dose.dart';
import 'package:health/models/health_note.dart';
import 'package:health/utils/health_date_format.dart';
import 'package:health/widgets/note_line_item.dart';
import 'package:health/widgets/status_tint_chip.dart';
import 'package:material_ui/material_ui.dart';

/// One card for several notes of the same single item logged at different
/// times on one day.
///
/// Collapsed (the default) it is one line: the span of times, the item's name
/// and a badge with the total. Tapping expands it into the item's name once,
/// then a grid of each note's time and badge; tapping anywhere else on the
/// card collapses it again. Expanded, each time and badge opens its own note on tap and asks to
/// delete it on long press, since the card has no swipe-to-delete.
///
/// The badge totals the doses when every note logs the item in one unit,
/// otherwise (and for symptoms and tools) it counts the notes as `×3`.
class const RepeatedItemNotesCard({
  required final List<HealthNote> notes,
  required final void Function(HealthNote note) onNoteActivated,
  required final void Function(HealthNote note) onNoteDeletionRequested,
}) extends StatefulWidget {
  @override
  State<RepeatedItemNotesCard> createState() => _RepeatedItemNotesCardState();
}

class _RepeatedItemNotesCardState() extends State<RepeatedItemNotesCard> {
  static const double _timeToBadgeGap = ELayout.spaceMd;

  bool _isExpanded = false;

  void _toggleExpanded() => setState(() => _isExpanded = !_isExpanded);

  @override
  Widget build(BuildContext context) {
    final NoteLineItem repeatedItem = NoteLineItem.listForOneLine(
      widget.notes.first,
    )!.single;
    if (!_isExpanded) return _collapsedCard(repeatedItem);
    return ECard(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(
        horizontal: ELayout.spaceMd,
        vertical: ELayout.spaceSm,
      ),
      onActivated: _toggleExpanded,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _accentStripe(repeatedItem),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  repeatedItem.buildTitle(),
                  const SizedBox(height: ELayout.spaceXs),
                  _timesAndBadges(context),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _collapsedCard(NoteLineItem repeatedItem) {
    return ECard(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(
        horizontal: ELayout.spaceMd,
        vertical: ELayout.spaceSm,
      ),
      onActivated: _toggleExpanded,
      child: Row(
        children: [
          Container(
            width: 3,
            height: 16,
            margin: const EdgeInsets.only(right: ELayout.spaceSm),
            decoration: BoxDecoration(
              color: repeatedItem.accentColor.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Text(_timeSpanCaption, style: EText.body.small.muted),
          ELayout.hSpace.lg,
          Flexible(child: repeatedItem.buildTitle()),
          ELayout.hSpace.md,
          StatusTintChip(
            text: _totalBadgeText,
            color: repeatedItem.accentColor,
            isCompact: true,
          ),
        ],
      ),
    );
  }

  /// Earliest to latest time; the notes arrive newest first.
  String get _timeSpanCaption {
    final String earliestTime = widget.notes.last.dateTime.hourMinuteAmPm;
    final String latestTime = widget.notes.first.dateTime.hourMinuteAmPm;
    if (earliestTime == latestTime) return earliestTime;
    return '$earliestTime – $latestTime';
  }

  String get _totalBadgeText {
    final List<DrugDose> doses = widget.notes
        .expand((note) => note.validDrugDoses)
        .toList();
    final bool isDoseLog =
        doses.length == widget.notes.length &&
        doses.every((dose) => dose.unit == doses.first.unit);
    if (!isDoseLog) return '×${widget.notes.length}';
    final double totalDosage = doses.fold(
      0.0,
      (total, dose) => total + dose.dosage,
    );
    return doses.first.copyWith(dosage: totalDosage).displayDosage;
  }

  Widget _accentStripe(NoteLineItem repeatedItem) {
    return Container(
      width: 3,
      margin: const EdgeInsets.only(right: ELayout.spaceSm),
      decoration: BoxDecoration(
        color: repeatedItem.accentColor.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  /// Equal-width cells, so the times and badges of every row line up.
  Widget _timesAndBadges(BuildContext context) {
    final List<NoteLineItem> noteItems = widget.notes.mapL(
      (note) => NoteLineItem.listForOneLine(note)!.single,
    );
    final double timeWidth =
        widget.notes
            .map(
              (note) => note.dateTime.hourMinuteAmPm.laidOutWidthIn(
                context,
                EText.body.small.muted,
              ),
            )
            .fold(0.0, math.max) +
        _timeToBadgeGap;
    final double badgeWidth = noteItems
        .map((item) => item.badgeWidthIn(context))
        .fold(0.0, math.max);
    return Wrap(
      spacing: ELayout.spaceLg,
      runSpacing: ELayout.spaceXs,
      children: [
        for (final (index, note) in widget.notes.indexed)
          SizedBox(
            width: timeWidth + badgeWidth,
            child: _timeAndBadge(note, noteItems[index], timeWidth),
          ),
      ],
    );
  }

  Widget _timeAndBadge(HealthNote note, NoteLineItem item, double timeWidth) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => widget.onNoteActivated(note),
      onLongPress: () => widget.onNoteDeletionRequested(note),
      child: Row(
        children: [
          SizedBox(
            width: timeWidth,
            child: Text(
              note.dateTime.hourMinuteAmPm,
              style: EText.body.small.muted,
            ),
          ),
          if (item.badgeText != null) item.buildBadge(),
        ],
      ),
    );
  }
}
