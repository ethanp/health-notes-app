import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:health_notes/theme/spacing.dart';
import 'package:intl/intl.dart';

class const DateTimeSection({
  required final bool isEditable,
  required final DateTime selectedDateTime,
  required final Function(DateTime) onDateTimeChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (isEditable) return _editableLayout(context);
    return _readOnlyLayout();
  }

  Widget _editableLayout(BuildContext context) {
    return ECard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Date & time', style: EText.sectionTitle),
          VSpace.m,
          Row(
            children: [
              Expanded(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_today),
                  title: Text(
                    DateFormat('EEEE, MMMM d, yyyy').format(selectedDateTime),
                  ),
                  subtitle: Text(DateFormat('h:mm a').format(selectedDateTime)),
                  onTap: () => _pickDateTime(context),
                ),
              ),
              _timeShiftButtons(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _timeShiftButtons() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _timeShiftButton('+1hr', const Duration(hours: 1)),
            _timeShiftButton('+15min', const Duration(minutes: 15)),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _timeShiftButton('-1hr', const Duration(hours: -1)),
            _timeShiftButton('-15min', const Duration(minutes: -15)),
          ],
        ),
      ],
    );
  }

  /// Disabled when the shift would land after now: a note can't be in the future.
  Widget _timeShiftButton(String label, Duration shift) {
    final DateTime shiftedDateTime = selectedDateTime.add(shift);
    return SizedBox(
      width: 64,
      child: TextButton(
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          minimumSize: const Size(0, 30),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
        ),
        onPressed: shiftedDateTime.isAfter(DateTime.now())
            ? null
            : () => onDateTimeChanged(shiftedDateTime),
        child: Text(label),
      ),
    );
  }

  Future<void> _pickDateTime(BuildContext context) async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: selectedDateTime,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (pickedDate == null || !context.mounted) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(selectedDateTime),
    );
    if (pickedTime == null) return;
    onDateTimeChanged(
      DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      ),
    );
  }

  Widget _readOnlyLayout() {
    return ECard(
      child: Row(
        children: [
          Expanded(
            child: Text(
              DateFormat('EEEE, MMMM d, yyyy').format(selectedDateTime),
              style: EText.body.large.primary,
            ),
          ),
          HSpace.m,
          Text(
            DateFormat('h:mm a').format(selectedDateTime),
            style: EText.body.medium.tertiary,
          ),
        ],
      ),
    );
  }
}
