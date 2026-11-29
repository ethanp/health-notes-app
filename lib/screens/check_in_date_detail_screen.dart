import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:health_notes/models/check_in.dart';
import 'package:health_notes/screens/check_in_form.dart';
import 'package:health_notes/widgets/health_notes_page.dart';
import 'package:health_notes/utils/health_date_format.dart';

class const CheckInDateDetailScreen({
  required final DateTime date,
  required final List<CheckIn> allCheckIns,
}) extends StatefulWidget {
  @override
  State<CheckInDateDetailScreen> createState() =>
      _CheckInDateDetailScreenState();
}

class _CheckInDateDetailScreenState() extends State<CheckInDateDetailScreen> {
  late final ScrollController scrollController;
  late final List<CheckIn> checkInsForDate;

  @override
  void initState() {
    super.initState();
    scrollController = ScrollController();
    checkInsForDate = filteredCheckIns;
    scrollToCheckIns();
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  void scrollToCheckIns() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients && checkInsForDate.isNotEmpty) {
        scrollController.animateTo(
          0.0,
          duration: EMotion.emphasized,
          curve: Curves.easeOut,
        );
      }
    });
  }

  List<CheckIn> get filteredCheckIns {
    final targetDate = widget.date.startOfDay;
    return widget.allCheckIns
        .where((checkIn) => checkIn.dateTime.sameDayAs(targetDate))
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
      controller: scrollController,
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
