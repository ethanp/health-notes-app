import 'package:ethan_sync/ethan_sync.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health/models/check_in.dart';
import 'package:health/models/drug_name.dart';
import 'package:health/models/health_note.dart';
import 'package:health/providers/check_in_metrics_provider.dart';
import 'package:health/providers/check_ins_provider.dart';
import 'package:health/providers/health_notes_provider.dart';
import 'package:health/providers/sync_provider.dart';
import 'package:health/screens/check_in_form.dart';
import 'package:health/screens/drug_trends_screen.dart';
import 'package:health/screens/symptom_trends_screen.dart';
import 'package:health/services/text_normalizer.dart';
import 'package:health/widgets/check_in_trends_chart.dart';
import 'package:health/widgets/sync_status_widget.dart';
import 'package:health/widgets/monthly_notes_chart.dart';
import 'package:health/widgets/recent_symptoms_chart.dart';
import 'package:health/widgets/searchable_stats_table.dart';
import 'package:health/widgets/stats_card.dart';
import 'package:health/widgets/activity_calendar.dart';
import 'package:health/widgets/activity_chart_mode.dart';
import 'package:health/widgets/health_notes_activity_calendar.dart';
import 'package:health/screens/check_in_date_detail_screen.dart';
import 'package:health/screens/health_note_date_detail_screen.dart';
import 'package:intl/intl.dart';

enum TrendsCategory() {
  notes,
  checkIns,
}

class const TrendsScreen() extends ConsumerStatefulWidget {
  @override
  ConsumerState<TrendsScreen> createState() => _TrendsScreenState();
}

class _TrendsScreenState() extends ConsumerState<TrendsScreen> {
  TrendsCategory selectedCategory = TrendsCategory.notes;
  bool showCharts = false;

  @override
  Widget build(BuildContext context) {
    final healthNotesAsync = ref.watch(healthNotesProvider);
    final checkInsAsync = ref.watch(checkInsProvider);
    final userMetricsAsync = ref.watch(checkInMetricsProvider);

    return EScaffoldShell(
      contentMaxWidth: double.infinity,
      appBar: EAppHeader(
        title: 'Trends',
        actions: [
          ActivityChartToggle(
            showCharts: showCharts,
            onShowChartsChanged: (show) => setState(() => showCharts = show),
          ),
          const ESyncPhaseIcon(),
          IconButton(
            tooltip: 'Add check-in',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const CheckInForm()),
            ),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: ActivityChartMode(
        showCharts: showCharts,
        child: trendsBody(healthNotesAsync, checkInsAsync, userMetricsAsync),
      ),
    );
  }

  Widget trendsBody(
    AsyncValue<List<HealthNote>> healthNotesAsync,
    AsyncValue<List<CheckIn>> checkInsAsync,
    AsyncValue userMetricsAsync,
  ) {
    return healthNotesAsync.when(
      skipLoadingOnReload: true,
      data: (notes) => notesLayer(notes, checkInsAsync, userMetricsAsync),
      loading: () => const SyncStatusWidget.loading(
        message: 'Loading your health trends...',
      ),
      error: (error, stack) => SyncStatusWidget.error(
        errorMessage: 'Error: $error',
        onRetry: () => ref.invalidate(healthNotesProvider),
      ),
    );
  }

  Widget notesLayer(
    List<HealthNote> notes,
    AsyncValue<List<CheckIn>> checkInsAsync,
    AsyncValue userMetricsAsync,
  ) {
    return checkInsAsync.when(
      skipLoadingOnReload: true,
      data: (checkIns) => metricsLayer(notes, checkIns, userMetricsAsync),
      loading: () => notes.isEmpty
          ? const SyncStatusWidget.loading(message: 'Loading check-ins...')
          : userMetricsAsync.when(
              skipLoadingOnReload: true,
              data: (_) => trendsContent(notes, []),
              loading: () => trendsContent(notes, []),
              error: (error, stack) => trendsContent(notes, []),
            ),
      error: (error, stack) => notes.isEmpty
          ? SyncStatusWidget.error(
              errorMessage: 'Error loading check-ins: $error',
              onRetry: () => ref.invalidate(checkInsProvider),
            )
          : userMetricsAsync.when(
              skipLoadingOnReload: true,
              data: (_) => trendsContent(notes, []),
              loading: () => trendsContent(notes, []),
              error: (error, stack) => trendsContent(notes, []),
            ),
    );
  }

  Widget metricsLayer(
    List<HealthNote> notes,
    List<CheckIn> checkIns,
    AsyncValue userMetricsAsync,
  ) {
    return userMetricsAsync.when(
      skipLoadingOnReload: true,
      data: (_) => _shouldShowEmptyState(notes, checkIns)
          ? emptyState()
          : trendsContent(notes, checkIns),
      loading: () => notes.isEmpty
          ? const SyncStatusWidget.loading(message: 'Loading metrics...')
          : trendsContent(notes, checkIns),
      error: (error, stack) => notes.isEmpty
          ? SyncStatusWidget.error(
              errorMessage: 'Error loading metrics: $error',
              onRetry: () => ref.invalidate(checkInMetricsProvider),
            )
          : trendsContent(notes, checkIns),
    );
  }

  bool _shouldShowEmptyState(List<HealthNote> notes, List<CheckIn> checkIns) {
    return notes.isEmpty && checkIns.isEmpty;
  }

  Widget emptyState() {
    return RefreshIndicator(
      onRefresh: () => ref.read(syncProvider.notifier).syncAllData(),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: EEmptyState(
              title: 'No data for trends yet',
              message: 'Add some health notes to see analytics',
              icon: Icons.bar_chart,
            ),
          ),
        ],
      ),
    );
  }

  Widget trendsContent(List<HealthNote> notes, List<CheckIn> checkIns) {
    return RefreshIndicator(
      onRefresh: () => ref.read(syncProvider.notifier).syncAllData(),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: ELayout.pagePadding.plusBottomInset(context),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                categorySelector(),
                ELayout.vSpace.xl,
                ...selectedCategorySections(notes, checkIns),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget categorySelector() {
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<TrendsCategory>(
        segments: const [
          ButtonSegment(
            value: TrendsCategory.notes,
            label: Text('Note Trends'),
          ),
          ButtonSegment(
            value: TrendsCategory.checkIns,
            label: Text('Check-in Trends'),
          ),
        ],
        selected: {selectedCategory},
        onSelectionChanged: (selection) {
          setState(() => selectedCategory = selection.first);
        },
      ),
    );
  }

  List<Widget> selectedCategorySections(
    List<HealthNote> notes,
    List<CheckIn> checkIns,
  ) {
    if (selectedCategory == TrendsCategory.checkIns) {
      return checkInSections(checkIns);
    }
    return noteSections(notes);
  }

  List<Widget> noteSections(List<HealthNote> notes) {
    final symptomStats = _countByMajorSymptom(notes);
    final drugStats = _countByDrugDisplay(notes);
    final monthlyStats = _noteCountByYearMonth(notes);
    final recentSymptomTrends = _majorSymptomCountsInPast30Days(notes);

    return [
      sectionHeader('Recent Symptom Trends (Last 30 Days)'),
      recentSymptomTrendsCard(recentSymptomTrends),
      ELayout.vSpace.xl,
      sectionHeader('All Symptoms'),
      SearchableStatsTable(
        searchPlaceholder: 'Search symptoms...',
        stats: symptomStats,
        onItemTap: _openSymptomTrends,
      ),
      ELayout.vSpace.xl,
      sectionHeader('All Drugs'),
      SearchableStatsTable(
        searchPlaceholder: 'Search drugs...',
        stats: drugStats,
        onItemTap: _openDrugTrends,
      ),
      ELayout.vSpace.xl,
      sectionHeader('Notes per Month'),
      monthlyTrendsCard(monthlyStats),
      ELayout.vSpace.xl,
      sectionHeader('Note Activity'),
      notesCalendar(notes),
    ];
  }

  List<Widget> checkInSections(List<CheckIn> checkIns) {
    return [
      sectionHeader('Check-in Metrics'),
      checkInTrendsSection(checkIns),
      ELayout.vSpace.xl,
      sectionHeader('Check-in Activity'),
      checkInsCalendar(checkIns),
    ];
  }

  Widget sectionHeader(String title) {
    return ESectionHeader(title: title);
  }

  Widget recentSymptomTrendsCard(Map<String, int> recentTrends) {
    if (recentTrends.isEmpty) {
      return StatsCard(
        statRows: [
          Text('No recent symptoms recorded', style: EText.body.medium.muted),
        ],
      );
    }

    return RecentSymptomsChart(
      symptomStats: recentTrends,
      onSymptomTap: _openSymptomTrends,
    );
  }

  Widget monthlyTrendsCard(Map<String, int> monthlyStats) {
    if (monthlyStats.isEmpty) {
      return StatsCard(
        statRows: [
          Text('No monthly data available', style: EText.body.medium.muted),
        ],
      );
    }

    return MonthlyNotesChart(monthlyStats: monthlyStats);
  }

  void _openSymptomTrends(String symptomName) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SymptomTrendsScreen(symptomName: symptomName),
      ),
    );
  }

  void _openDrugTrends(String drugName) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DrugTrendsScreen(drugName: DrugName(drugName)),
      ),
    );
  }

  String formatMonth(String monthKey) {
    final parts = monthKey.split('-');
    if (parts.length != 2) return monthKey;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    if (year == null || month == null) return monthKey;
    return DateFormat('MMMM yyyy').format(DateTime(year, month));
  }

  Map<String, int> _countByMajorSymptom(List<HealthNote> notes) {
    return CaseInsensitiveAggregator.countByCaseInsensitiveDisplay(
      notes
          .where((note) => note.hasSymptoms)
          .expand((note) => note.validSymptoms.map((s) => s.majorComponent))
          .where((symptom) => symptom.isNotEmpty),
    );
  }

  Map<String, int> _countByDrugDisplay(List<HealthNote> notes) {
    final counts = <DrugName, int>{};
    for (final dose
        in notes
            .expand((note) => note.drugDoses)
            .where((dose) => dose.name.isNotEmpty)) {
      counts[dose.name] = (counts[dose.name] ?? 0) + 1;
    }
    return {for (final count in counts.entries) count.key.display: count.value};
  }

  Map<String, int> _noteCountByYearMonth(List<HealthNote> notes) {
    return notes
        .map(
          (note) =>
              '${note.dateTime.year}-${note.dateTime.month.toString().padLeft(2, '0')}',
        )
        .fold<Map<String, int>>(
          {},
          (map, monthKey) =>
              map..update(monthKey, (count) => count + 1, ifAbsent: () => 1),
        );
  }

  Map<String, int> _majorSymptomCountsInPast30Days(List<HealthNote> notes) {
    final thirtyDaysAgo = DateTime.now().shiftedByDays(-30);

    return CaseInsensitiveAggregator.countByCaseInsensitiveDisplay(
      notes
          .where(
            (note) => note.dateTime.isAfter(thirtyDaysAgo) && note.hasSymptoms,
          )
          .expand((note) => note.validSymptoms.map((s) => s.majorComponent))
          .where((symptom) => symptom.isNotEmpty),
    );
  }

  Widget notesCalendar(List<HealthNote> notes) {
    if (notes.isEmpty) return const SizedBox.shrink();

    return HealthNotesActivityCalendar(
      notes: notes,
      onDateTap: (date) => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              HealthNoteDateDetailScreen(date: date, allNotes: notes),
        ),
      ),
      gridHeight: 320,
      scrollToEnd: true,
    );
  }

  Widget checkInsCalendar(List<CheckIn> checkIns) {
    if (checkIns.isEmpty) return const SizedBox.shrink();

    return CheckInsActivityCalendar(
      checkIns: checkIns,
      onDateTap: (date) => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              CheckInDateDetailScreen(date: date, allCheckIns: checkIns),
        ),
      ),
      gridHeight: 320,
      scrollToEnd: true,
    );
  }

  Widget checkInTrendsSection(List<CheckIn> checkIns) {
    final userMetricsAsync = ref.watch(checkInMetricsProvider);

    return userMetricsAsync.when(
      skipLoadingOnReload: true,
      data: (userMetrics) {
        if (checkIns.isEmpty) {
          return StatsCard(
            statRows: [
              Text(
                'No check-in data available',
                style: EText.body.medium.muted,
              ),
            ],
          );
        }
        return CheckInTrendsChart(checkIns: checkIns, userMetrics: userMetrics);
      },
      loading: () =>
          const SyncStatusWidget.section(message: 'Loading check-in trends...'),
      error: (error, stack) => SyncStatusWidget.error(
        errorMessage: 'Error loading metrics: $error',
        onRetry: () => ref.invalidate(checkInMetricsProvider),
      ),
    );
  }
}
