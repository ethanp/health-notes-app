import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health/models/check_in.dart';
import 'package:health/providers/check_ins_provider.dart';
import 'package:health/screens/check_in_form.dart';
import 'package:health/widgets/health_notes_page.dart';
import 'package:health/utils/health_date_format.dart';

class const CheckInDateDetailScreen({required final DateTime date})
    extends ConsumerStatefulWidget {
  @override
  ConsumerState<CheckInDateDetailScreen> createState() =>
      _CheckInDateDetailScreenState();
}

class _CheckInDateDetailScreenState()
    extends ConsumerState<CheckInDateDetailScreen> {
  /// Read from the provider on every build, so a check-in edited from this
  /// screen shows (and re-opens in the form) with its saved values.
  List<CheckIn> get checkInsForDate {
    final List<CheckIn> savedCheckIns =
        ref.watch(checkInsProvider).value ?? const [];
    return savedCheckIns
        .where((checkIn) => checkIn.dateTime.sameDayAs(widget.date.startOfDay))
        .toList();
  }

  void showEditCheckInForm(CheckIn checkIn) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CheckInForm(
          checkIn: checkIn,
          title: 'Edit Check-in',
          saveButtonText: 'Update',
        ),
      ),
    );
  }

  Widget header() {
    return Container(
      padding: const EdgeInsets.all(ELayout.spaceLg),
      decoration: BoxDecoration(
        color: EColors.backgroundLift,
        border: Border(
          bottom: BorderSide(
            color: EColors.textSecondary.withValues(alpha: 0.2),
            width: 0.5,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(widget.date.weekdayMonthDayYear, style: EText.sectionTitle),
          IconButton(
            tooltip: 'Close',
            onPressed: () => Navigator.of(context).pop(),
            icon: Icon(Icons.close, color: EColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget checkInItem(CheckIn checkIn) {
    return Container(
      margin: const EdgeInsets.only(bottom: ELayout.spaceMd),
      decoration: BoxDecoration(
        color: EColors.backgroundLift,
        borderRadius: ELayout.borderRadiusMd,
        border: Border.all(
          color: EColors.textSecondary.withValues(alpha: 0.1),
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: () => showEditCheckInForm(checkIn),
        child: Padding(
          padding: const EdgeInsets.all(ELayout.spaceLg),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(checkIn.metricName, style: EText.cardTitle),
                    ELayout.vSpace.xs,
                    Text(
                      checkIn.dateTime.hourMinuteAmPm,
                      style: EText.body.small.secondary,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: ELayout.spaceMd,
                  vertical: ELayout.spaceSm,
                ),
                decoration: BoxDecoration(
                  color: EColors.accent,
                  borderRadius: ELayout.borderRadiusLg,
                ),
                child: Text(
                  '${checkIn.rating}',
                  style: EText.body.medium.semibold.white.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget checkInsList() {
    if (checkInsForDate.isEmpty) {
      return emptyState();
    }

    return ListView.builder(
      padding: ELayout.pagePadding.plusBottomInset(context),
      itemCount: checkInsForDate.length,
      itemBuilder: (context, index) {
        return checkInItem(checkInsForDate[index]);
      },
    );
  }

  Widget emptyState() {
    return Container(
      padding: const EdgeInsets.all(ELayout.spaceXl),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.calendar_today, size: 48, color: EColors.textSecondary),
            ELayout.vSpace.lg,
            Text(
              'No check-ins for this date',
              style: EText.body.medium.primary,
            ),
            ELayout.vSpace.sm,
            Text(
              'Check-ins will appear here when you add them',
              style: EText.body.small.secondary,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return HealthNotesPage(
      title: 'Check-ins',
      body: Column(
        children: [
          header(),
          Expanded(child: checkInsList()),
        ],
      ),
    );
  }
}
