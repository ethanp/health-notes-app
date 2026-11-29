import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:health_notes/models/medication_schedule.dart';

class const ScheduleKindStarter({
  required final ValueChanged<ScheduleKind> onKindSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: ELayout.pagePadding.plusBottomInset(context),
      children: [
        Text('What kind of course?', style: EText.sectionTitle),
        ELayout.vSpace.lg,
        ScheduleKindStarterCard(
          title: 'Taper',
          caption: '40mg for 7 mornings, then 30mg for 3 mornings',
          onActivated: () => onKindSelected(ScheduleKind.taper),
        ),
        ScheduleKindStarterCard(
          title: 'Times each day',
          caption: '200mg at 10:30 AM, 200mg at 4:30 PM, 300mg at 10:30 PM',
          onActivated: () => onKindSelected(ScheduleKind.daily),
        ),
      ],
    );
  }
}

class const ScheduleKindStarterCard({
  required final String title,
  required final String caption,
  required final VoidCallback onActivated,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: ELayout.spaceLg),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onActivated,
          borderRadius: ELayout.borderRadiusMd,
          child: ECard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: EText.cardTitle),
                ELayout.vSpace.sm,
                Text(caption, style: EText.body.medium.tertiary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
