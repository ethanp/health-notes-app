import 'package:clock/clock.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:health/models/drug_name.dart';
import 'package:health/theme/app_theme.dart';
import 'package:health/widgets/app_filter_chip.dart';
import 'package:health/widgets/health_notes_page.dart';
import 'package:intl/intl.dart';

class const FilterModal({
  required final DateTime? selectedDate,
  required final DrugName? selectedDrug,
  required final List<DrugName> availableDrugs,
  required final Function(DateTime?) onDateChanged,
  required final Function(DrugName?) onDrugChanged,
}) extends StatefulWidget {
  @override
  State<FilterModal> createState() => _FilterModalState();
}

class _FilterModalState() extends State<FilterModal> {
  DateTime? _tempSelectedDate;
  DrugName? _tempSelectedDrug;
  bool _isDatePickerVisible = false;

  @override
  void initState() {
    super.initState();
    _tempSelectedDate = widget.selectedDate;
    _tempSelectedDrug = widget.selectedDrug;
  }

  @override
  Widget build(BuildContext context) {
    return HealthNotesPage(
      title: 'Filters',
      leading: IconButton(
        tooltip: 'Back',
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(Icons.arrow_back_rounded),
      ),
      actions: [
        TextButton(
          onPressed: applyFilters,
          child: Text('Apply', style: EText.body.medium.semibold.accent),
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.all(ELayout.spaceLg),
        children: [
          ELayout.vSpace.xl,
          dateFilterSection(),
          ELayout.vSpace.xl,
          drugFilterSection(),
          if (_isDatePickerVisible) ...[ELayout.vSpace.xl, inlineDatePicker()],
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget dateFilterSection() {
    return EDitheredDecoratedBox(
      padding: const EdgeInsets.all(ELayout.spaceLg),
      decoration: AppComponents.filterChip,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Filter by date', style: EText.sectionTitle),
          ELayout.vSpace.lg,
          Row(
            children: [
              Expanded(child: dateSelectorButton()),
              if (_tempSelectedDate != null) ...[
                ELayout.hSpace.sm,
                clearDateButton(),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget dateSelectorButton() {
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: _tempSelectedDate != null
            ? EColors.accent
            : EColors.surface,
        foregroundColor: _tempSelectedDate != null
            ? Colors.white
            : EColors.textPrimary,
        padding: const EdgeInsets.symmetric(vertical: ELayout.spaceMd),
        shape: RoundedRectangleBorder(borderRadius: ELayout.borderRadiusSm),
      ),
      onPressed: () =>
          setState(() => _isDatePickerVisible = !_isDatePickerVisible),
      child: Text(
        _tempSelectedDate != null
            ? DateFormat('M/d/yyyy').format(_tempSelectedDate!)
            : 'Select Date',
        style: _tempSelectedDate != null
            ? EText.body.medium.semibold.white
            : EText.body.medium,
      ),
    );
  }

  Widget clearDateButton() {
    return IconButton.filled(
      tooltip: 'Clear date',
      style: IconButton.styleFrom(backgroundColor: EColors.danger),
      onPressed: () => setState(() => _tempSelectedDate = null),
      icon: const Icon(Icons.close, color: Colors.white, size: 16),
    );
  }

  Widget drugFilterSection() {
    return EDitheredDecoratedBox(
      padding: const EdgeInsets.all(ELayout.spaceLg),
      decoration: AppComponents.filterChip,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Filter by drug', style: EText.sectionTitle),
          ELayout.vSpace.lg,
          if (widget.availableDrugs.isEmpty)
            Text('No drugs recorded yet', style: EText.body.medium.tertiary)
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: widget.availableDrugs
                  .map((drug) => drugChip(drug))
                  .toList(),
            ),
        ],
      ),
    );
  }

  Widget drugChip(DrugName drug) {
    return AppFilterChip(
      label: drug.display,
      isActive: _tempSelectedDrug == drug,
      onTap: () => setState(
        () => _tempSelectedDrug = _tempSelectedDrug == drug ? null : drug,
      ),
    );
  }

  Widget inlineDatePicker() {
    return Container(
      padding: const EdgeInsets.all(ELayout.spaceLg),
      decoration: AppComponents.inputField,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Select date', style: EText.sectionTitle),
              IconButton(
                tooltip: 'Close date picker',
                onPressed: () => setState(() => _isDatePickerVisible = false),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          ELayout.vSpace.lg,
          CalendarDatePicker(
            initialDate: _tempSelectedDate ?? clock.now(),
            firstDate: DateTime(clock.now().year - 5),
            lastDate: DateTime(clock.now().year + 5),
            onDateChanged: (date) => setState(() => _tempSelectedDate = date),
          ),
        ],
      ),
    );
  }

  void applyFilters() {
    widget.onDateChanged(_tempSelectedDate);
    widget.onDrugChanged(_tempSelectedDrug);
    Navigator.of(context).pop();
  }
}
