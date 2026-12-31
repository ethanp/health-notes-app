import 'package:clock/clock.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

class const DateTimeSection({
  required final bool isEditable,
  required final DateTime selectedDateTime,
  required final Function(DateTime) onDateTimeChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return EPanel(
      title: 'Date & time',
      child: isEditable ? _editableLayout(context) : _dateAndTime(),
    );
  }

  Widget _editableLayout(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: () => _pickDateTime(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: ELayout.spaceXs),
            child: _dateAndTime(),
          ),
        ),
        ELayout.vSpace.sm,
        Row(
          spacing: ELayout.spaceSm,
          children: [
            _timeShiftButton('-1hr', const Duration(hours: -1)),
            _timeShiftButton('-15min', const Duration(minutes: -15)),
            _timeShiftButton('+15min', const Duration(minutes: 15)),
            _timeShiftButton('+1hr', const Duration(hours: 1)),
          ],
        ),
      ],
    );
  }

  Widget _dateAndTime() {
    return Row(
      children: [
        const Icon(Icons.calendar_today, size: 18, color: EColors.accentGlow),
        ELayout.hSpace.md,
        Expanded(
          child: Text(
            DateFormat('EEE, MMM d, yyyy').format(selectedDateTime),
            style: EText.body.large.primary,
          ),
        ),
        ELayout.hSpace.md,
        Text(
          DateFormat('h:mm a').format(selectedDateTime),
          style: EText.body.large.primary,
        ),
      ],
    );
  }

  /// Disabled when the shift would land after now: a note can't be in the future.
  Widget _timeShiftButton(String label, Duration shift) {
    final DateTime shiftedDateTime = selectedDateTime.add(shift);
    return Expanded(
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: EColors.accentGlow,
          padding: EdgeInsets.zero,
          minimumSize: const Size(0, 30),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(borderRadius: ELayout.borderRadiusSm),
          side: const BorderSide(color: EColors.border),
        ),
        onPressed: shiftedDateTime.isAfter(clock.now())
            ? null
            : () => onDateTimeChanged(shiftedDateTime),
        child: Text(label, maxLines: 1),
      ),
    );
  }

  Future<void> _pickDateTime(BuildContext context) async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: selectedDateTime,
      firstDate: DateTime(2000),
      lastDate: clock.now().add(const Duration(days: 1)),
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
}
