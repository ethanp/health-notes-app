import 'package:ethan_sync/ethan_sync.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health/models/check_in_metric.dart';
import 'package:health/providers/check_in_metrics_provider.dart';
import 'package:health/providers/sync_provider.dart';
import 'package:health/screens/metric_edit_screen.dart';
import 'package:health/ui/check_in_metric_appearance.dart';
import 'package:health/widgets/app_dialogs.dart';
import 'package:health/widgets/health_notes_page.dart';

class const MetricsManagementScreen() extends ConsumerStatefulWidget {
  @override
  ConsumerState<MetricsManagementScreen> createState() =>
      _MetricsManagementScreenState();
}

class _MetricsManagementScreenState()
    extends ConsumerState<MetricsManagementScreen> {
  @override
  Widget build(BuildContext context) {
    final metricsAsync = ref.watch(checkInMetricsProvider);

    return HealthNotesPage(
      title: 'Manage Metrics',
      leading: TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Done'),
      ),
      actions: [
        const ESyncPhaseIcon(),
        IconButton(
          tooltip: 'Sync',
          onPressed: () async {
            await ref.read(syncProvider.notifier).forceSyncAllData();
          },
          icon: const Icon(Icons.sync),
        ),
        IconButton(
          tooltip: 'Add metric',
          onPressed: () => _showAddMetricDialog(context),
          icon: const Icon(Icons.add),
        ),
      ],
      body: metricsBody(metricsAsync),
    );
  }

  Widget metricsBody(AsyncValue<List<CheckInMetric>> metricsAsync) {
    return metricsAsync.when(
      skipLoadingOnReload: true,
      data: (metrics) => metricsList(metrics),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => metricsError(error),
    );
  }

  Widget metricsError(Object error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.warning_amber, size: 48, color: EColors.danger),
          ELayout.vSpace.lg,
          Text('Failed to load metrics', style: EText.headline.small),
          ELayout.vSpace.sm,
          Text(
            error.toString(),
            style: EText.body.medium,
            textAlign: TextAlign.center,
          ),
          ELayout.vSpace.lg,
          FilledButton(
            onPressed: () => ref.invalidate(checkInMetricsProvider),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget metricsList(List<CheckInMetric> metrics) {
    if (metrics.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.bar_chart, size: 64, color: EColors.textMuted),
            ELayout.vSpace.lg,
            Text('No metrics yet', style: EText.headline.small),
            ELayout.vSpace.sm,
            Text(
              'Add your first metric to start tracking your health',
              style: EText.body.medium,
              textAlign: TextAlign.center,
            ),
            ELayout.vSpace.xl,
            FilledButton(
              onPressed: () => _showAddMetricDialog(context),
              child: const Text('Add Metric'),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.fromLTRB(
        ELayout.spaceLg,
        8,
        ELayout.spaceLg,
        ELayout.spaceLg,
      ).plusBottomInset(context),
      itemCount: metrics.length,
      itemBuilder: (context, index) => metricTile(metrics[index]),
    );
  }

  Widget metricTile(CheckInMetric metric) {
    // ignore: avoid_unnecessary_containers
    return Container(
      key: ValueKey(metric.id),
      margin: const EdgeInsets.only(bottom: 6),
      child: ECard(
        margin: const EdgeInsets.all(ELayout.spaceLg),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: ELayout.spaceMd,
            vertical: ELayout.spaceSm,
          ),
          leading: metricIcon(metric),
          title: metricTitle(metric),
          subtitle: metricSubtitle(metric),
          trailing: metricActions(metric),
        ),
      ),
    );
  }

  Widget metricIcon(CheckInMetric metric) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: metric.color.withValues(alpha: 0.2),
        borderRadius: ELayout.borderRadiusSm,
      ),
      child: Icon(metric.icon, color: metric.color, size: 16),
    );
  }

  Widget metricTitle(CheckInMetric metric) {
    return Text(metric.name, style: EText.body.medium.semibold);
  }

  Widget metricSubtitle(CheckInMetric metric) {
    return Text(metric.type.description, style: EText.body.medium.muted);
  }

  Widget metricActions(CheckInMetric metric) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Edit metric',
          onPressed: () => _showEditMetricDialog(context, metric),
          icon: const Icon(Icons.edit, size: 18, color: EColors.accent),
        ),
        IconButton(
          tooltip: 'Delete metric',
          onPressed: () => _showDeleteMetricDialog(context, metric),
          icon: const Icon(Icons.delete, size: 18, color: EColors.danger),
        ),
      ],
    );
  }

  void _showAddMetricDialog(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const MetricEditScreen()));
  }

  void _showEditMetricDialog(BuildContext context, CheckInMetric metric) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => MetricEditScreen(metric: metric)),
    );
  }

  void _showDeleteMetricDialog(BuildContext context, CheckInMetric metric) {
    showDialog(
      context: context,
      builder: (context) => AppAlertDialogs.confirmDestructive(
        title: 'Delete Metric',
        content:
            'Are you sure you want to delete "${metric.name}"? This action cannot be undone.',
        confirmText: 'Delete',
        cancelText: 'Cancel',
        isDestructive: true,
      ),
    ).then((result) async {
      if (result == true) {
        await ref
            .read(checkInMetricsProvider.notifier)
            .deleteCheckInMetric(metric.id);
      }
    });
  }
}
