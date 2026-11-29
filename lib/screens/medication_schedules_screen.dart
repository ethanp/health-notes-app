import 'package:ethan_sync/ethan_sync.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health_notes/models/medication_schedule.dart';
import 'package:health_notes/providers/medication_schedules_provider.dart';
import 'package:health_notes/providers/sync_provider.dart';
import 'package:health_notes/screens/medication_schedule_detail_screen.dart';
import 'package:health_notes/screens/medication_schedule_form.dart';
import 'package:health_notes/widgets/medication_schedule/schedule_card.dart';
import 'package:health_notes/widgets/medication_schedule/schedule_scaffold.dart';
import 'package:health_notes/widgets/sync_status_widget.dart';

class const MedicationSchedulesScreen() extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedulesAsync = ref.watch(medicationSchedulesProvider);
    return MedicationScheduleScaffold(
      title: 'Schedules',
      actions: [
        IconButton(
          tooltip: 'Add schedule',
          onPressed: () => _showScheduleForm(context),
          icon: const Icon(Icons.add),
        ),
      ],
      body: schedulesAsync.when(
        data: (schedules) {
          if (schedules.isEmpty) {
            if (!ref.watch(hasCompletedFirstDownloadProvider)) {
              return SyncStatusWidget.syncing();
            }
            return _emptyState(context, ref);
          }
          return _schedulesList(context, ref, schedules);
        },
        loading: () =>
            const SyncStatusWidget.loading(message: 'Loading schedules...'),
        error: (error, stack) => SyncStatusWidget.error(
          errorMessage: 'Error: $error',
          onRetry: () => ref.invalidate(medicationSchedulesProvider),
        ),
      ),
    );
  }

  Widget _emptyState(BuildContext context, WidgetRef ref) {
    return RefreshIndicator(
      onRefresh: () => ref.read(syncProvider.notifier).syncAllData(),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.all(ELayout.spaceXl),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.medication_outlined,
                        size: 48,
                        color: EColors.accentGlow,
                      ),
                      ELayout.vSpace.lg,
                      Text('No schedules yet', style: EText.headline.small),
                      ELayout.vSpace.sm,
                      Text(
                        'A taper like prednisone, or times each day like gabapentin.',
                        style: EText.body.medium.tertiary,
                        textAlign: TextAlign.center,
                      ),
                      ELayout.vSpace.xl,
                      FilledButton(
                        onPressed: () => _showScheduleForm(context),
                        child: const Text('Set up a schedule'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _schedulesList(
    BuildContext context,
    WidgetRef ref,
    List<MedicationSchedule> schedules,
  ) {
    final active = schedules
        .where((schedule) => schedule.isListedAsActive)
        .toList();
    final ended = schedules.where((schedule) => schedule.hasEnded).toList();
    return RefreshIndicator(
      onRefresh: () => ref.read(syncProvider.notifier).syncAllData(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: ELayout.pagePadding.plusBottomInset(context),
        children: [
          ..._section(context, title: 'Active', schedules: active),
          if (active.isNotEmpty && ended.isNotEmpty) ELayout.vSpace.xl,
          ..._section(context, title: 'Ended', schedules: ended),
        ],
      ),
    );
  }

  List<Widget> _section(
    BuildContext context, {
    required String title,
    required List<MedicationSchedule> schedules,
  }) {
    if (schedules.isEmpty) return [];
    return [
      Text(title, style: EText.sectionTitle),
      ELayout.vSpace.sm,
      ...schedules.map(
        (schedule) => ScheduleCard(
          schedule: schedule,
          onActivated: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  MedicationScheduleDetailScreen(scheduleId: schedule.id),
            ),
          ),
        ),
      ),
    ];
  }

  void _showScheduleForm(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const MedicationScheduleForm()),
    );
  }
}
