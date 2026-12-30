import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health/models/condition.dart';
import 'package:health/models/symptom.dart';
import 'package:health/models/symptom_component_index.dart';
import 'package:health/providers/conditions_provider.dart';
import 'package:health/providers/pinned_symptom_components_provider.dart';
import 'package:health/providers/symptom_component_provider.dart';
import 'package:health/screens/condition_form.dart';
import 'package:health/ui/note_entry_kind.dart';
import 'package:health/ui/condition_appearance.dart';
import 'package:health/widgets/component_picker_sheet.dart';
import 'package:health/widgets/condition_badge.dart';
import 'package:health/widgets/health_note_form/folding_note_field.dart';
import 'package:health/widgets/health_note_form/form_controllers.dart';
import 'package:health/widgets/note_summary_rows.dart';

class const SymptomsSection({
  required final bool isEditable,
  required final List<Symptom> symptoms,
  required final Map<int, SymptomControllers> controllers,
  required final Function(int) onRemove,
  required final Function(
    int, {
    int? severityLevel,
    String? majorComponent,
    String? minorComponent,
    String? additionalNotes,
    String? conditionId,
  })
  onUpdate,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Pre-load providers so they're ready when user taps a selector
    if (isEditable) {
      ref.watch(symptomComponentIndexProvider);
      ref.watch(conditionsProvider);
    }

    return EPanel(title: 'Symptoms', child: _content(context, ref));
  }

  Widget _content(BuildContext context, WidgetRef ref) {
    if (!isEditable) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: symptoms.mapL(
          (symptom) => SymptomSummaryRow(symptom: symptom),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, symptom) in symptoms.indexed) ...[
          if (index > 0) const Divider(height: ELayout.spaceLg),
          ELayout.vSpace.sm,
          _editableItem(context, ref, index, symptom, controllers[index]!),
        ],
      ],
    );
  }

  Widget _editableItem(
    BuildContext context,
    WidgetRef ref,
    int index,
    Symptom symptom,
    SymptomControllers controllers,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _componentSelectors(context, ref, index, symptom),
        ELayout.vSpace.sm,
        _severityRow(index, symptom, controllers),
        FoldingNoteField(
          controller: controllers.additionalNotes,
          onChanged: (value) => onUpdate(index, additionalNotes: value),
          minLines: 2,
          decoration: NoteEntryKind.symptom.sunkenFieldDecoration(
            label: 'Note',
            hint: 'Optional',
          ),
          builder: (noteField, startWriting) => Column(
            children: [
              if (noteField != null) ...[ELayout.vSpace.md, noteField],
              ELayout.vSpace.sm,
              Row(
                children: [
                  Expanded(
                    child: _conditionLinkRow(context, ref, index, symptom),
                  ),
                  if (noteField == null)
                    NoteEntryKind.symptom.addNoteButton(
                      onPressed: startWriting,
                    ),
                  IconButton(
                    tooltip: 'Remove symptom',
                    onPressed: () => onRemove(index),
                    icon: const Icon(
                      Icons.delete_outline,
                      color: EColors.danger,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _componentSelectors(
    BuildContext context,
    WidgetRef ref,
    int index,
    Symptom symptom,
  ) {
    return Row(
      children: [
        Expanded(
          child: _componentSelector(
            label: 'Major',
            chosen: symptom.majorComponent,
            onTap: () => _showMajorPicker(context, ref, index, symptom),
          ),
        ),
        ELayout.hSpace.sm,
        Expanded(
          child: _componentSelector(
            label: 'Minor',
            chosen: symptom.minorComponent,
            onTap: !symptom.hasMajorComponent
                ? null
                : () => _showMinorPicker(context, ref, index, symptom),
          ),
        ),
      ],
    );
  }

  Widget _componentSelector({
    required String label,
    required String chosen,
    required VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: ELayout.borderRadiusMd,
      child: InputDecorator(
        decoration: NoteEntryKind.symptom
            .sunkenFieldDecoration(label: label)
            .copyWith(enabled: onTap != null),
        child: Row(
          children: [
            Expanded(
              child: Text(
                chosen.isEmpty ? 'Choose' : chosen,
                style: chosen.isEmpty
                    ? EText.body.medium.muted
                    : EText.body.medium,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Icon(
              Icons.unfold_more,
              size: 18,
              color: NoteEntryKind.symptom.color.withValues(
                alpha: onTap == null ? 0.3 : 1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showMajorPicker(
    BuildContext context,
    WidgetRef ref,
    int index,
    Symptom symptom,
  ) {
    final indexAsync = ref.read(symptomComponentIndexProvider);
    final componentIndex = indexAsync.value;

    final conditionsAsync = ref.read(conditionsProvider);
    final activeConditionIds = conditionsAsync.maybeWhen(
      data: (conditions) => conditions
          .where((condition) => condition.isActive)
          .map((condition) => condition.id)
          .toSet(),
      orElse: () => <String>{},
    );

    ComponentPickerSheet.show(
      context,
      title: 'Select Major Component',
      components: componentIndex?.getMajorComponents() ?? const [],
      onSelect: (name) {
        onUpdate(index, majorComponent: name);
        if (componentIndex == null) return;
        _autoPopulateMinorAndCondition(
          ref,
          index,
          name,
          componentIndex,
          activeConditionIds,
        );
      },
      onTogglePin: (component) {
        ref
            .read(pinnedSymptomComponentsProvider.notifier)
            .toggleMajorPin(component.normalizedName);
      },
      onCreate: (name) {
        onUpdate(
          index,
          majorComponent: name,
          minorComponent: '',
          conditionId: '',
        );
      },
    );
  }

  void _showMinorPicker(
    BuildContext context,
    WidgetRef ref,
    int index,
    Symptom symptom,
  ) {
    final indexAsync = ref.read(symptomComponentIndexProvider);
    final componentIndex = indexAsync.value;

    final conditionsAsync = ref.read(conditionsProvider);
    final activeConditionIds = conditionsAsync.maybeWhen(
      data: (conditions) => conditions
          .where((condition) => condition.isActive)
          .map((condition) => condition.id)
          .toSet(),
      orElse: () => <String>{},
    );

    ComponentPickerSheet.show(
      context,
      title: 'Select Minor Component',
      subtitle: symptom.majorComponent,
      components:
          componentIndex?.getMinorComponents(symptom.majorComponent) ??
          const [],
      onSelect: (name) {
        onUpdate(index, minorComponent: name);
        if (componentIndex == null) return;
        _applyPairDefaults(
          ref,
          index,
          symptom.majorComponent,
          name,
          componentIndex,
          activeConditionIds,
        );
      },
      onTogglePin: (component) {
        ref
            .read(pinnedSymptomComponentsProvider.notifier)
            .toggleMinorPin(
              symptom.majorComponent.trim().toLowerCase(),
              component.normalizedName,
            );
      },
      onCreate: (name) {
        onUpdate(index, minorComponent: name, conditionId: '');
      },
    );
  }

  void _autoPopulateMinorAndCondition(
    WidgetRef ref,
    int index,
    String majorName,
    SymptomComponentIndex componentIndex,
    Set<String> activeConditionIds,
  ) {
    final defaultMinor = componentIndex.getDefaultMinor(majorName) ?? '';
    onUpdate(index, minorComponent: defaultMinor);
    _applyPairDefaults(
      ref,
      index,
      majorName,
      defaultMinor,
      componentIndex,
      activeConditionIds,
    );
  }

  void _applyPairDefaults(
    WidgetRef ref,
    int index,
    String majorName,
    String minorName,
    SymptomComponentIndex componentIndex,
    Set<String> activeConditionIds,
  ) {
    final defaultConditionId = componentIndex.getDefaultConditionId(
      majorName,
      minorName,
      activeConditionIds,
    );
    onUpdate(index, conditionId: defaultConditionId ?? '');

    final defaultSeverity = componentIndex.getDefaultSeverity(
      majorName,
      minorName,
    );
    onUpdate(index, severityLevel: defaultSeverity);
  }

  Widget _severityRow(
    int index,
    Symptom symptom,
    SymptomControllers controllers,
  ) {
    return Row(
      children: [
        // InputDecorator draws a floating label at 3/4 of its style's size.
        Text(
          'SEVERITY',
          style: NoteEntryKind.symptom.fieldLabelStyle.apply(
            fontSizeFactor: 0.75,
          ),
        ),
        ELayout.hSpace.sm,
        Expanded(
          child: Slider(
            value: symptom.severityLevel.toDouble(),
            min: 1,
            max: 10,
            divisions: 9,
            activeColor: NoteEntryKind.symptom.color,
            onChanged: (value) {
              onUpdate(index, severityLevel: value.round());
              controllers.severity.text = value.round().toString();
            },
          ),
        ),
        ELayout.hSpace.sm,
        SizedBox(
          width: 40,
          child: Text(
            '${symptom.severityLevel}',
            style: EText.body.medium,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  Widget _conditionLinkRow(
    BuildContext context,
    WidgetRef ref,
    int index,
    Symptom symptom,
  ) {
    if (symptom.hasLinkedCondition) {
      return Row(
        children: [
          ConditionBadge(conditionId: symptom.conditionId!),
          ELayout.hSpace.sm,
          TextButton(
            onPressed: () => onUpdate(index, conditionId: ''),
            child: Text(
              'Remove',
              style: EText.caption.copyWith(color: EColors.danger),
            ),
          ),
        ],
      );
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: () => _showConditionPicker(context, ref, index),
        icon: const Icon(Icons.healing, size: 14),
        label: Text(
          'Link Condition',
          style: EText.body.small.copyWith(color: EColors.accent),
        ),
      ),
    );
  }

  void _showConditionPicker(BuildContext context, WidgetRef ref, int index) {
    final conditionsAsync = ref.read(conditionsProvider);

    conditionsAsync.when(
      skipLoadingOnReload: true,
      data: (conditions) {
        final activeConditions = conditions.where((c) => c.isActive).toList();

        showModalBottomSheet<void>(
          context: context,
          builder: (sheetContext) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.all(ELayout.spaceLg),
                  child: Text('Link to condition', style: EText.sectionTitle),
                ),
                ...activeConditions.map(
                  (condition) => ListTile(
                    leading: Icon(
                      condition.icon,
                      color: condition.color,
                      size: 18,
                    ),
                    title: Text(condition.name),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      onUpdate(index, conditionId: condition.id);
                    },
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.add, color: EColors.accent),
                  title: const Text('New Condition'),
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    final newCondition = await Navigator.of(context)
                        .push<Condition>(
                          MaterialPageRoute(
                            builder: (routeContext) => const ConditionForm(),
                          ),
                        );
                    if (newCondition != null) {
                      onUpdate(index, conditionId: newCondition.id);
                    }
                  },
                ),
                ListTile(
                  title: const Text('Cancel'),
                  onTap: () => Navigator.of(sheetContext).pop(),
                ),
              ],
            ),
          ),
        );
      },
      loading: () {},
      error: (e, st) {},
    );
  }
}
