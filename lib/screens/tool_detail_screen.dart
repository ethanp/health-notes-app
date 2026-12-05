import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health/models/health_note.dart';
import 'package:health/models/health_tool.dart';
import 'package:health/models/health_tool_category.dart';
import 'package:health/providers/health_notes_provider.dart';
import 'package:health/providers/health_tools_provider.dart';
import 'package:health/screens/health_note_view_screen.dart';
import 'package:health/theme/app_theme.dart';
import 'package:health/utils/health_date_format.dart';
import 'package:health/utils/note_filter_utils.dart';
import 'package:health/widgets/app_dialogs.dart';
import 'package:health/widgets/health_notes_page.dart';
import 'package:health/widgets/health_notes_search_field.dart';
import 'package:health/widgets/sync_status_widget.dart';
import 'package:health/widgets/activity_chart_mode.dart';
import 'package:health/widgets/tool_activity_calendar.dart';
import 'package:health/widgets/tool_note_card.dart';

class const ToolDetailScreen({
  required final String toolId,
  final String? toolName,
}) extends ConsumerStatefulWidget {
  @override
  ConsumerState<ToolDetailScreen> createState() => _ToolDetailScreenState();
}

class _ToolDetailScreenState() extends ConsumerState<ToolDetailScreen> {
  final TextEditingController searchController = TextEditingController();
  String searchQuery = '';
  bool showCharts = false;

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final toolAsync = ref.watch(toolByIdProvider(widget.toolId));
    final notesAsync = ref.watch(healthNotesProvider);

    return HealthNotesPage(
      title: widget.toolName ?? 'Tool Details',
      actions: [
        ActivityChartToggle(
          showCharts: showCharts,
          onShowChartsChanged: (show) => setState(() => showCharts = show),
        ),
      ],
      body: ActivityChartMode(
        showCharts: showCharts,
        child: toolAsync.when(
          skipLoadingOnReload: true,
          data: (tool) => notesAsync.when(
            skipLoadingOnReload: true,
            data: (notes) => buildContent(context, tool, notes),
            loading: () =>
                const SyncStatusWidget.loading(message: 'Loading notes...'),
            error: (error, stack) =>
                Center(child: Text('Error: $error', style: EText.error)),
          ),
          loading: () =>
              const SyncStatusWidget.loading(message: 'Loading tool...'),
          error: (error, stack) =>
              Center(child: Text('Error: $error', style: EText.error)),
        ),
      ),
    );
  }

  Widget buildContent(
    BuildContext context,
    HealthTool? tool,
    List<HealthNote> allNotes,
  ) {
    final toolNotes = NoteFilterUtils.byToolId(allNotes, widget.toolId);

    if (toolNotes.isEmpty) {
      return EEmptyState(
        title: 'No usage history',
        message: 'This tool hasn\'t been applied to any health notes yet',
        icon: Icons.build,
      );
    }

    final sortedNotes = NoteFilterUtils.sortByDateDescending(toolNotes);
    final activityData = toolUseCountByDay(sortedNotes);
    final filteredNotes = notesMatchingQuery(sortedNotes);
    final toolName = tool?.name ?? widget.toolName ?? 'Tool';

    return RefreshIndicator(
      onRefresh: () => ref.read(healthNotesProvider.notifier).refreshNotes(),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: ELayout.pagePadding.plusBottomInset(context),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                if (tool != null) ...[toolHeaderCard(tool), ELayout.vSpace.xl],
                statisticsCard(sortedNotes),
                ELayout.vSpace.xl,
                ToolActivityCalendar(
                  toolName: toolName,
                  activityData: activityData,
                  onDateTap: (context, date, count) =>
                      handleDateTap(context, date, count, sortedNotes),
                ),
                ELayout.vSpace.xl,
                searchSection(),
                ELayout.vSpace.xl,
                notesSection(filteredNotes),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget toolHeaderCard(HealthTool tool) {
    final categoryAsync = ref.watch(categoryByIdProvider(tool.categoryId));

    return ECard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: ELayout.toolbarControlHeight,
                height: ELayout.toolbarControlHeight,
                decoration: AppComponents.tintedSolidDecoration(
                  EColors.accent,
                  radius: ELayout.radiusMd,
                  borderWidth: 0,
                ),
                child: Icon(Icons.build, color: EColors.accent, size: 20),
              ),
              ELayout.hSpace.lg,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tool.name, style: EText.sectionTitle),
                    ELayout.vSpace.xs,
                    categoryAsync.when(
                      skipLoadingOnReload: true,
                      data: (category) => category != null
                          ? categoryBadge(category)
                          : const SizedBox.shrink(),
                      loading: () => const SizedBox.shrink(),
                      error: (error, stack) => const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (tool.description.isNotEmpty) ...[
            ELayout.vSpace.lg,
            Text(tool.description, style: EText.body.medium.secondary),
          ],
        ],
      ),
    );
  }

  Widget categoryBadge(HealthToolCategory category) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: EColors.surface,
        borderRadius: ELayout.borderRadiusSm,
      ),
      child: Text(category.name, style: EText.caption),
    );
  }

  Widget statisticsCard(List<HealthNote> notes) {
    final totalUses = notes.fold<int>(
      0,
      (sum, note) =>
          sum +
          note.appliedTools.where((t) => t.toolId == widget.toolId).length,
    );

    final firstUse = notes.isNotEmpty ? notes.last.dateTime : null;
    final lastUse = notes.isNotEmpty ? notes.first.dateTime : null;

    final monthsSpan = firstUse != null && lastUse != null
        ? (lastUse.difference(firstUse).inDays / 30).clamp(1, double.infinity)
        : 1.0;
    final avgPerMonth = (totalUses / monthsSpan).toStringAsFixed(1);

    return ECard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Statistics', style: EText.sectionTitle),
          ELayout.vSpace.lg,
          Row(
            children: [
              Expanded(child: statItem('Total Uses', '$totalUses')),
              ELayout.hSpace.lg,
              Expanded(
                child: statItem(
                  'First Applied',
                  firstUse != null ? firstUse.monthDayYear : '-',
                ),
              ),
            ],
          ),
          ELayout.vSpace.lg,
          Row(
            children: [
              Expanded(
                child: statItem(
                  'Last Applied',
                  lastUse != null ? lastUse.monthDayYear : '-',
                ),
              ),
              ELayout.hSpace.lg,
              Expanded(child: statItem('Uses / Month', avgPerMonth)),
            ],
          ),
        ],
      ),
    );
  }

  Widget statItem(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(ELayout.spaceMd),
      decoration: BoxDecoration(
        color: EColors.surface,
        borderRadius: ELayout.borderRadiusSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: EText.caption),
          ELayout.vSpace.xs,
          Text(value, style: EText.headline.medium),
        ],
      ),
    );
  }

  Widget searchSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Search Notes', style: EText.label.large),
        ELayout.vSpace.sm,
        HealthNotesSearchField(
          controller: searchController,
          placeholder: 'Search notes...',
          onChanged: (query) => setState(() => searchQuery = query),
        ),
      ],
    );
  }

  Widget notesSection(List<HealthNote> notes) {
    if (notes.isEmpty) {
      return EEmptyState(
        title: 'No matching notes',
        message: 'Try adjusting your search terms',
        icon: Icons.search,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Health notes (${notes.length})', style: EText.sectionTitle),
        ELayout.vSpace.sm,
        ...notes.map((note) => ToolNoteCard(note: note, toolId: widget.toolId)),
      ],
    );
  }

  Map<DateTime, int> toolUseCountByDay(List<HealthNote> notes) {
    final countByDay = <DateTime, int>{};

    for (final note in notes) {
      final dateKey = note.dateTime.startOfDay;
      final usageCount = note.appliedTools
          .where((t) => t.toolId == widget.toolId)
          .length;
      countByDay.update(
        dateKey,
        (count) => count + usageCount,
        ifAbsent: () => usageCount,
      );
    }

    return countByDay;
  }

  List<HealthNote> notesMatchingQuery(List<HealthNote> notes) {
    if (searchQuery.isEmpty) return notes;
    return NoteFilterUtils.bySearchQuery(notes, searchQuery);
  }

  void handleDateTap(
    BuildContext context,
    DateTime date,
    int count,
    List<HealthNote> allNotes,
  ) {
    if (count == 0) {
      showDateInfoDialog(
        context: context,
        date: date,
        message: 'No uses on this date.',
      );
      return;
    }

    final notesForDate = allNotes
        .where((note) => note.dateTime.sameDayAs(date))
        .toList();

    if (notesForDate.isEmpty) {
      showDateInfoDialog(
        context: context,
        date: date,
        message: '$count use${count == 1 ? '' : 's'} on this date.',
      );
      return;
    }

    if (notesForDate.length == 1) {
      final note = notesForDate.first;
      final appliedTool = note.appliedTools.firstWhere(
        (t) => t.toolId == widget.toolId,
        orElse: () => note.appliedTools.first,
      );

      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(date.weekdayMonthDayYear),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              usageBadge(count),
              if (appliedTool.note.isNotEmpty) ...[
                ELayout.vSpace.lg,
                Text(appliedTool.note, style: EText.body.medium),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => HealthNoteViewScreen(note: note),
                  ),
                );
              },
              child: const Text('View Note'),
            ),
          ],
        ),
      );
    } else {
      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(date.weekdayMonthDayYear),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              usageBadge(count),
              ELayout.vSpace.lg,
              Text(
                'Applied in ${notesForDate.length} note${notesForDate.length == 1 ? '' : 's'}',
                style: EText.body.medium.white,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
            ...notesForDate
                .take(3)
                .map(
                  (note) => TextButton(
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => HealthNoteViewScreen(note: note),
                        ),
                      );
                    },
                    child: Text(note.dateTime.hourMinuteAmPm),
                  ),
                ),
          ],
        ),
      );
    }
  }

  Widget usageBadge(int count) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: ELayout.spaceMd,
        vertical: ELayout.spaceSm,
      ),
      decoration: BoxDecoration(
        color: EColors.accent.withValues(alpha: 0.2),
        borderRadius: ELayout.borderRadiusLg,
        border: Border.all(
          color: EColors.accent.withValues(alpha: 0.4),
          width: 1,
        ),
      ),
      child: Text(
        '$count use${count == 1 ? '' : 's'}',
        style: EText.label.medium.copyWith(
          color: EColors.accent,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
