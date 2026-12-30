import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health/models/applied_tool.dart';
import 'package:health/models/drug_dose.dart';
import 'package:health/models/health_note.dart';
import 'package:health/models/health_tool.dart';
import 'package:health/models/medication_schedule.dart';
import 'package:health/models/symptom.dart';
import 'package:health/providers/health_notes_provider.dart';
import 'package:health/providers/health_tools_provider.dart';
import 'package:health/providers/medication_recommendations_provider.dart';
import 'package:health/providers/symptom_suggestions_provider.dart';
import 'package:health/services/symptom_suggestions_service.dart';
import 'package:health/ui/note_entry_kind.dart';
import 'package:health/widgets/applied_tool_picker_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// One tap that puts a whole entry in the note.
class const _EntryShortcut({
  required final String name,
  required final String caption,
  required final bool isInNote,
  required final VoidCallback onActivated,
  final bool isDueNow = false,
});

/// Symptom, medication and tool tiles. Each adds a blank entry from its top and
/// offers the entries used last (and doses due that day) underneath.
class const AddEntryTiles({
  super.key,
  required final List<Symptom> symptoms,
  required final List<DrugDose> drugDoses,
  required final List<AppliedTool> appliedTools,
  required final List<ScheduledDoseOccurrence> dueOccurrences,
  required final ScheduledDoseOccurrence? nearestDue,
  required final VoidCallback onBlankSymptomRequested,
  required final ValueChanged<Symptom> onSymptomSelected,
  required final VoidCallback onBlankDoseRequested,
  required final ValueChanged<DrugDose> onDoseSelected,
  required final ValueChanged<ScheduledDoseOccurrence> onDueDoseSelected,
  required final VoidCallback onSchedulesRequested,
  required final ValueChanged<HealthTool> onToolSelected,
}) extends ConsumerWidget {
  static const _shortcutsPerTile = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _tile(
              kind: NoteEntryKind.symptom,
              onBlankRequested: onBlankSymptomRequested,
              shortcuts: _symptomShortcuts(ref),
            ),
          ),
          ELayout.hSpace.sm,
          Expanded(
            child: _tile(
              kind: NoteEntryKind.medication,
              onBlankRequested: onBlankDoseRequested,
              shortcuts: _medicationShortcuts(ref),
              corner: _schedulesButton(),
            ),
          ),
          ELayout.hSpace.sm,
          Expanded(
            child: _tile(
              kind: NoteEntryKind.tool,
              onBlankRequested: () => _showToolPicker(context),
              shortcuts: _toolShortcuts(ref),
            ),
          ),
        ],
      ),
    );
  }

  List<_EntryShortcut> _symptomShortcuts(WidgetRef ref) {
    final List<SymptomSuggestion> suggestions =
        ref.watch(symptomSuggestionsProvider).asData?.value ?? const [];
    return suggestions.mapL(
      (suggestion) => _EntryShortcut(
        name: suggestion.majorComponent,
        caption: suggestion.minorComponent,
        isInNote: symptoms.any(
          (symptom) =>
              SymptomSuggestion(
                majorComponent: symptom.majorComponent,
                minorComponent: symptom.minorComponent,
                lastSeverityLevel: symptom.severityLevel,
              ) ==
              suggestion,
        ),
        onActivated: () => onSymptomSelected(
          SymptomSuggestionsService.createSymptomFromSuggestion(suggestion),
        ),
      ),
    );
  }

  /// Every dose still due that day, then the latest doses of other medications.
  List<_EntryShortcut> _medicationShortcuts(WidgetRef ref) {
    final List<DrugDose> recentDoses =
        ref.watch(medicationRecommendationsProvider).asData?.value.recent ??
        const [];
    return [
      for (final occurrence in dueOccurrences)
        _EntryShortcut(
          name: occurrence.medicationName.display,
          caption: [
            occurrence.amountCaption,
            occurrence.whenCaption,
            ?occurrence.stepProgressCaption,
          ].join('\n'),
          isInNote: false,
          isDueNow:
              nearestDue?.scheduledDoseId == occurrence.scheduledDoseId &&
              nearestDue?.scheduleId == occurrence.scheduleId,
          onActivated: () => onDueDoseSelected(occurrence),
        ),
      for (final recentDose
          in recentDoses
              .where(
                (dose) => dueOccurrences.every(
                  (occurrence) => occurrence.medicationName != dose.name,
                ),
              )
              .take(_shortcutsPerTile))
        _EntryShortcut(
          name: recentDose.displayName,
          caption: recentDose.displayDosage,
          isInNote: drugDoses.any(
            (dose) => dose.strengthIdentity == recentDose.strengthIdentity,
          ),
          // Without the old note's schedule link: this is a new, unplanned dose.
          onActivated: () => onDoseSelected(
            DrugDose(
              name: recentDose.name,
              dosage: recentDose.dosage,
              unit: recentDose.unit,
            ),
          ),
        ),
    ];
  }

  List<_EntryShortcut> _toolShortcuts(WidgetRef ref) {
    final List<HealthNote> notes =
        ref.watch(healthNotesProvider).value ?? const [];
    final List<HealthTool> tools =
        ref.watch(healthToolsProvider).value ?? const [];
    final Map<String, HealthTool> toolsById = {
      for (final tool in tools) tool.id: tool,
    };
    final List<HealthNote> newestFirst = [...notes]
      ..sort((left, right) => right.dateTime.compareTo(left.dateTime));
    final Set<HealthTool> lastUsedTools = {
      for (final note in newestFirst)
        for (final appliedTool in note.appliedTools)
          ?toolsById[appliedTool.toolId],
    };
    return [
      for (final tool in lastUsedTools.take(_shortcutsPerTile))
        _EntryShortcut(
          name: tool.name,
          caption: '',
          isInNote: appliedTools.any(
            (appliedTool) => appliedTool.toolId == tool.id,
          ),
          onActivated: () => onToolSelected(tool),
        ),
    ];
  }

  Widget _tile({
    required NoteEntryKind kind,
    required VoidCallback onBlankRequested,
    required List<_EntryShortcut> shortcuts,
    Widget? corner,
  }) {
    return Material(
      color: kind.color.withValues(alpha: 0.10),
      shape: RoundedRectangleBorder(
        borderRadius: ELayout.borderRadiusMd,
        side: BorderSide(color: kind.color.withValues(alpha: 0.55)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                onTap: onBlankRequested,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: ELayout.spaceMd,
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Balances the plus, so the icon stays centered.
                          const SizedBox(width: 16),
                          Icon(kind.icon, color: kind.color, size: 24),
                          Icon(Icons.add, color: kind.color, size: 16),
                        ],
                      ),
                      ELayout.vSpace.xs,
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: ELayout.spaceXs,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            kind.name.capitalize,
                            style: EText.sectionTitle,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              for (final shortcut in shortcuts)
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
                  child: _shortcutButton(kind, shortcut),
                ),
            ],
          ),
          if (corner != null) Positioned(top: 0, right: 0, child: corner),
        ],
      ),
    );
  }

  /// Once its entry is in the note a shortcut is ticked and inert, so a second
  /// tap can neither duplicate the entry nor discard what was typed on it.
  Widget _shortcutButton(NoteEntryKind kind, _EntryShortcut shortcut) {
    final bool isFilled = shortcut.isInNote || shortcut.isDueNow;
    final String caption = shortcut.isDueNow
        ? 'now · ${shortcut.caption}'
        : shortcut.caption;
    return Material(
      color: isFilled
          ? kind.color.withValues(alpha: 0.28)
          : EColors.background.withValues(alpha: 0.55),
      shape: RoundedRectangleBorder(
        borderRadius: ELayout.borderRadiusSm,
        side: BorderSide(
          color: kind.color.withValues(alpha: isFilled ? 0.9 : 0.3),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: shortcut.isInNote ? null : shortcut.onActivated,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Column(
            children: [
              Text(
                shortcut.isInNote ? '✓ ${shortcut.name}' : shortcut.name,
                style: EText.label.small.primary,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (caption.isNotEmpty)
                Text(
                  caption,
                  style: EText.caption.size(ELayout.typeSize(11)),
                  textAlign: TextAlign.center,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _schedulesButton() {
    return IconButton(
      tooltip: 'Medication schedules',
      onPressed: onSchedulesRequested,
      visualDensity: VisualDensity.compact,
      iconSize: 15,
      icon: const Icon(Icons.calendar_month_outlined),
    );
  }

  void _showToolPicker(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => AppliedToolPickerSheet(
        appliedTools: appliedTools,
        onSelect: (tool) {
          onToolSelected(tool);
          Navigator.of(sheetContext).pop();
        },
      ),
    );
  }
}
