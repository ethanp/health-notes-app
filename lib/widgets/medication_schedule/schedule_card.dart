import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:health_notes/models/medication_schedule.dart';

import 'schedule_kind_chip.dart';

class const ScheduleCard({
  required final MedicationSchedule schedule,
  required final VoidCallback onActivated,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: ELayout.spaceMd),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onActivated,
          borderRadius: ELayout.borderRadiusMd,
          child: ECard(child: _cardBody()),
        ),
      ),
    );
  }

  Widget _cardBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                schedule.medicationName.display,
                style: EText.cardTitle,
              ),
            ),
            ELayout.hSpace.sm,
            ScheduleKindChip(kind: schedule.kind),
          ],
        ),
        ELayout.vSpace.sm,
        Text(schedule.sentence, style: EText.body.medium),
        ELayout.vSpace.xs,
        Text(schedule.listCaption, style: EText.caption.tertiary),
      ],
    );
  }
}
