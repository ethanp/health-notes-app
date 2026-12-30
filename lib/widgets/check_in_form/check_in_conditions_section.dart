import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:health/models/condition_entry.dart';
import 'package:health/screens/condition_form.dart';
import 'package:health/theme/app_theme.dart';
import 'package:health/ui/condition_appearance.dart';
import 'package:health/utils/symptom_severity.dart';

class const CheckInConditionsSection({
  required final bool conditionsLoaded,
  required final List<ConditionEntryDraft> conditionDrafts,
  required final VoidCallback onAddCondition,
  required final void Function(int index) onConditionRemoved,
  required final VoidCallback onDraftChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return EPanel(
      title: 'Active conditions',
      status: _addConditionButton(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Log entries for active conditions',
            style: EText.body.small.tertiary,
          ),
          ELayout.vSpace.lg,
          if (!conditionsLoaded)
            const Center(child: CircularProgressIndicator())
          else if (conditionDrafts.isEmpty)
            const CheckInNoConditionsMessage()
          else
            ...conditionDrafts.asMap().entries.map(
              (entry) => CheckInConditionEntryCard(
                draft: entry.value,
                onRemoved: () => onConditionRemoved(entry.key),
                onDraftChanged: onDraftChanged,
              ),
            ),
        ],
      ),
    );
  }

  Widget _addConditionButton() {
    return TextButton.icon(
      onPressed: onAddCondition,
      style: TextButton.styleFrom(
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: ELayout.spaceXs),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      icon: const Icon(Icons.add, size: 16),
      label: Text('Add', style: EText.label.medium.copyWith(height: 1.2)),
    );
  }

  static Future<void> showAddConditionOptions({
    required BuildContext context,
    required Future<void> Function() onAfterConditionCreated,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Create New Condition'),
              onTap: () async {
                Navigator.of(sheetContext).pop();
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ConditionForm(),
                  ),
                );
                await onAfterConditionCreated();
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
  }
}

class const CheckInNoConditionsMessage() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(ELayout.spaceLg),
      decoration: BoxDecoration(
        color: EColors.surface,
        borderRadius: ELayout.borderRadiusSm,
      ),
      child: Center(
        child: Text(
          'No active conditions to log',
          style: EText.body.medium.muted,
        ),
      ),
    );
  }
}

class const CheckInConditionEntryCard({
  required final ConditionEntryDraft draft,
  required final VoidCallback onRemoved,
  required final VoidCallback onDraftChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: ELayout.spaceMd),
      padding: const EdgeInsets.all(ELayout.spaceMd),
      decoration: BoxDecoration(
        color: EColors.surface,
        borderRadius: ELayout.borderRadiusSm,
        border: Border.all(color: draft.color.withValues(alpha: 0.3), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _header(),
          ELayout.vSpace.lg,
          _severitySlider(),
          ELayout.vSpace.lg,
          _phasePicker(),
          ELayout.vSpace.lg,
          _notesField(),
          ELayout.vSpace.lg,
          _resolveToggle(),
        ],
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: AppComponents.tintedSolidDecoration(
            draft.color,
            radius: 14,
            borderWidth: 0,
          ),
          child: Icon(Icons.healing, size: 14, color: draft.color),
        ),
        ELayout.hSpace.sm,
        Expanded(child: Text(draft.conditionName, style: EText.cardTitle)),
        IconButton(
          tooltip: 'Remove condition',
          onPressed: onRemoved,
          icon: Icon(
            Icons.cancel,
            color: EColors.danger.withValues(alpha: 0.7),
            size: 20,
          ),
        ),
      ],
    );
  }

  Widget _severitySlider() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Severity', style: EText.label.medium),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: SymptomSeverity.fourBucketGreenYellowOrangeRed(
                  draft.severity,
                ),
                borderRadius: ELayout.borderRadiusSm,
              ),
              child: Text(
                '${draft.severity}/10',
                style: EText.label.small.copyWith(color: Colors.white),
              ),
            ),
          ],
        ),
        ELayout.vSpace.xs,
        Slider(
          value: draft.severity.toDouble(),
          min: 1,
          max: 10,
          divisions: 9,
          activeColor: SymptomSeverity.fourBucketGreenYellowOrangeRed(
            draft.severity,
          ),
          onChanged: (value) {
            draft.severity = value.round();
            onDraftChanged();
          },
        ),
      ],
    );
  }

  Widget _phasePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Phase', style: EText.label.medium),
        ELayout.vSpace.xs,
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: ConditionPhase.values.map((phase) {
            final isSelected = draft.phase == phase;
            return GestureDetector(
              onTap: () {
                draft.phase = phase;
                onDraftChanged();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: ELayout.spaceMd,
                  vertical: ELayout.spaceSm,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? phase.color.withValues(alpha: 0.2)
                      : EColors.surfaceRaised,
                  borderRadius: ELayout.borderRadiusLg,
                  border: Border.all(
                    color: isSelected ? phase.color : EColors.borderStrong,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Text(
                  phase.displayName,
                  style: EText.caption.copyWith(
                    color: isSelected ? phase.color : EColors.textSecondary,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _notesField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Notes', style: EText.label.medium),
        ELayout.vSpace.xs,
        TextField(
          maxLines: 2,
          style: EText.body.small,
          onChanged: (value) => draft.notes = value,
          decoration: InputDecoration(
            hintText: 'Optional notes for this condition...',
            hintStyle: EText.body.medium.muted.size(13),
            filled: true,
            fillColor: EColors.surfaceRaised,
            border: OutlineInputBorder(
              borderRadius: ELayout.borderRadiusSm,
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }

  Widget _resolveToggle() {
    return Row(
      children: [
        Switch(
          value: draft.markResolved,
          onChanged: (value) {
            draft.markResolved = value;
            onDraftChanged();
          },
          activeThumbColor: EColors.success,
        ),
        ELayout.hSpace.sm,
        Expanded(
          child: Text(
            'Mark as resolved after this entry',
            style: EText.body.small.secondary,
          ),
        ),
      ],
    );
  }
}
