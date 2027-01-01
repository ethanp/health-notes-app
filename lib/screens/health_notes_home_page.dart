import 'package:clock/clock.dart';
import 'package:health/bothering/bothering_answer.dart';
import 'package:health/bothering/bothering_card.dart';
import 'package:health/app_identity.dart';
import 'package:ethan_sync/ethan_sync.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health/models/drug_name.dart';
import 'package:health/models/grouped_health_notes.dart';
import 'package:health/models/health_note.dart';
import 'package:health/providers/health_notes_provider.dart';
import 'package:health/screens/filter_modal.dart';
import 'package:health/screens/add_health_note_screen.dart';
import 'package:health/screens/health_note_view_screen.dart';
import 'package:health/widgets/app_dialogs.dart';
import 'package:health/widgets/app_filter_chip.dart';
import 'package:health/widgets/health_notes_search_field.dart';
import 'package:health/widgets/health_note_card.dart';
import 'package:health/widgets/note_line_item.dart';
import 'package:health/widgets/repeated_item_notes_card.dart';
import 'package:health/widgets/animated_welcome_card.dart';
import 'package:health/widgets/refreshable_list_view.dart';
import 'package:health/widgets/sync_status_widget.dart';
import 'package:intl/intl.dart';

class const HealthNotesHomePage() extends ConsumerStatefulWidget {
  @override
  ConsumerState<HealthNotesHomePage> createState() =>
      _HealthNotesHomePageState();
}

class _HealthNotesHomePageState()
    extends ConsumerState<HealthNotesHomePage>
    with TickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _historyScrollController = ScrollController();
  String _searchQuery = '';
  DateTime? _selectedDate;
  DrugName? _selectedDrug;
  late AnimationController _animationController;
  late Animation<double> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: EMotion.emphasized,
      vsync: this,
    );
    _slideAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: EMotion.curve),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _historyScrollController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void navigateToView(HealthNote note) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => HealthNoteViewScreen(note: note)),
    );
  }

  void clearFilters() {
    setState(() {
      _searchQuery = '';
      _selectedDate = null;
      _selectedDrug = null;
      _searchController.clear();
    });
  }

  bool get _isFiltering =>
      _searchQuery.isNotEmpty || _selectedDate != null || _selectedDrug != null;

  List<HealthNote> filterNotes(List<HealthNote> notes) {
    return notes.where((note) {
      bool matchesSearch = note.matchesSearch(_searchQuery);

      bool matchesDate =
          _selectedDate == null ||
          (note.dateTime.year == _selectedDate!.year &&
              note.dateTime.month == _selectedDate!.month &&
              note.dateTime.day == _selectedDate!.day);

      bool matchesDrug = _selectedDrug == null || note.hasDrug(_selectedDrug!);

      return matchesSearch && matchesDate && matchesDrug;
    }).toList();
  }

  List<DrugName> getUniqueDrugs(List<HealthNote> notes) {
    return notes
        .expand((note) => note.drugDoses)
        .map((dose) => dose.name)
        .where((name) => name.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
  }

  /// Brings the "Anything bothering you?" card into view when something,
  /// such as a link from another app, starts it listening.
  void _showBotheringCard() {
    clearFilters();
    if (_historyScrollController.hasClients) {
      _historyScrollController.jumpTo(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(botheringProvider.select((answer) => answer.phase), (_, phase) {
      if (phase == BotheringPhase.listening) _showBotheringCard();
    });
    final groupedNotesAsync = ref.watch(groupedHealthNotesProvider);

    return EScaffoldShell(
      contentMaxWidth: double.infinity,
      appBar: EAppHeader(
        title: AppIdentity.displayName,
        actions: [
          const ESyncPhaseIcon(),
          IconButton(
            tooltip: 'Add note',
            onPressed: () => AddHealthNoteScreen.show(context),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: groupedNotesAsync.when(
        skipLoadingOnReload: true,
        data: (groupedNotes) {
          if (groupedNotes.isEmpty) {
            if (!ref.watch(hasCompletedFirstDownloadProvider)) {
              return SyncStatusWidget.syncing();
            }
            return emptyTable();
          }
          return filteredContent(groupedNotes);
        },
        loading: () => const SyncStatusWidget.loading(
          message: 'Loading your health notes...',
        ),
        error: (error, stack) =>
            Center(child: Text('Error: $error', style: EText.error)),
      ),
    );
  }

  Widget filteredContent(List<GroupedHealthNotes> groupedNotes) {
    final allNotes = groupedNotes.expand((group) => group.notes).toList();
    final filteredNotes = filterNotes(allNotes);
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 0.1),
        end: Offset.zero,
      ).animate(_slideAnimation),
      child: Column(
        children: [
          searchBar(),
          if (_isFiltering) filterChips(allNotes),
          Expanded(
            child: filteredNotes.isEmpty
                ? noResultsMessage(_isFiltering)
                : groupedTable(groupedNotes, filteredNotes),
          ),
        ],
      ),
    );
  }

  Widget searchBar() {
    return Container(
      margin: const EdgeInsets.all(ELayout.spaceLg),
      child: Row(
        children: [
          Expanded(
            child: HealthNotesSearchField(
              controller: _searchController,
              placeholder: 'Search your health notes...',
              onChanged: (value) => setState(() => _searchQuery = value),
              onClear: _searchQuery.isNotEmpty
                  ? () => setState(() {
                      _searchQuery = '';
                      _searchController.clear();
                    })
                  : null,
            ),
          ),
          ELayout.hSpace.sm,
          IconButton(
            tooltip: 'Filters',
            onPressed: () => showFilterModal(),
            icon: const Icon(Icons.tune),
          ),
        ],
      ),
    );
  }

  void showFilterModal() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FilterModal(
          selectedDate: _selectedDate,
          selectedDrug: _selectedDrug,
          availableDrugs: getUniqueDrugs(
            ref.read(healthNotesProvider).value ?? [],
          ),
          onDateChanged: (date) => setState(() => _selectedDate = date),
          onDrugChanged: (drug) => setState(() => _selectedDrug = drug),
        ),
      ),
    );
  }

  Widget filterChips(List<HealthNote> notes) {
    return Container(
      height: 50,
      margin: const EdgeInsets.symmetric(horizontal: ELayout.spaceLg),
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          if (_selectedDate != null)
            filterChip(
              'Date: ${DateFormat('M/d/yyyy').format(_selectedDate!)}',
              () => setState(() => _selectedDate = null),
            ),
          if (_selectedDrug != null)
            filterChip(
              'Drug: ${_selectedDrug!.display}',
              () => setState(() => _selectedDrug = null),
            ),
          if (_isFiltering)
            filterChip('Clear All', clearFilters, isClearAll: true),
        ],
      ),
    );
  }

  Widget filterChip(
    String label,
    VoidCallback onTap, {
    bool isClearAll = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(right: ELayout.spaceSm),
      child: AppFilterChip(label: label, isActive: isClearAll, onTap: onTap),
    );
  }

  Widget noResultsMessage(bool hasActiveFilters) {
    if (hasActiveFilters) {
      return EEmptyState(
        title: 'No matches found',
        message: 'Try adjusting your search or filters to find what you\'re looking for',
        icon: Icons.search,
      );
    } else {
      return AnimatedWelcomeCard(
        title: 'Welcome to ${AppIdentity.displayName}',
        message: 'Start tracking your health journey by adding your first note',
        icon: Icons.favorite,
        iconColor: EColors.accent,
        action: FilledButton.icon(
          onPressed: () => AddHealthNoteScreen.show(context),
          icon: const Icon(Icons.add),
          label: const Text('Add First Note'),
        ),
      );
    }
  }

  Widget emptyTable() {
    return EPullToRefresh(
      onRefresh: () async {
        await ref.read(healthNotesProvider.notifier).refreshNotes();
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(ELayout.spaceLg),
              child: BotheringCard(),
            ),
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: AnimatedWelcomeCard(
              title: 'Welcome to ${AppIdentity.displayName}',
              message: 'Start tracking your health journey by adding your first note',
              icon: Icons.favorite,
              iconColor: EColors.accent,
              action: FilledButton.icon(
                onPressed: () => AddHealthNoteScreen.show(context),
                icon: const Icon(Icons.add),
                label: const Text('Add First Note'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget groupedTable(
    List<GroupedHealthNotes> groupedNotes,
    List<HealthNote> filteredNotes,
  ) {
    final filteredNoteIds = filteredNotes.map((note) => note.id).toSet();
    final visibleGroups = groupedNotes.where((group) {
      final visibleNotes = group.notes
          .where((note) => filteredNoteIds.contains(note.id))
          .toList();
      return visibleNotes.isNotEmpty;
    }).toList();

    return EHistoryDateScrubber(
      days: visibleGroups.mapL(
        (group) => EHistoryDateScrubberDay(
          date: group.date,
          itemCount: group.notes
              .where((note) => filteredNoteIds.contains(note.id))
              .length,
        ),
      ),
      scrollController: _historyScrollController,
      child: RefreshableListView<GroupedHealthNotes>(
        header: _isFiltering ? null : const BotheringCard(),
        controller: _historyScrollController,
        primary: false,
        onReloadRequested: () async {
          await ref.read(healthNotesProvider.notifier).refreshNotes();
        },
        items: visibleGroups,
        itemBuilder: (group) => groupedNotesSection(group, filteredNoteIds),
      ),
    );
  }

  Widget groupedNotesSection(
    GroupedHealthNotes group,
    Set<String> filteredNoteIds,
  ) {
    final visibleNotes = group.notes
        .where((note) => filteredNoteIds.contains(note.id))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        groupHeader(group.date, visibleNotes.length),
        ..._noteCardsPackingRepeats(visibleNotes),
      ],
    );
  }

  Future<void> _confirmAndDeleteNote(HealthNote note) async {
    final HealthNotesNotifier healthNotesNotifier = ref.read(
      healthNotesProvider.notifier,
    );
    if (!await AppAlertDialogs.confirmDeletingNote(context, note)) return;
    await healthNotesNotifier.deleteNote(note.id);
  }

  /// Consecutive notes of the same single item share one card; every other
  /// note keeps its own swipe-to-delete card.
  List<Widget> _noteCardsPackingRepeats(List<HealthNote> notes) {
    final String? savedNoteId = ref.watch(
      botheringProvider.select((answer) => answer.savedNoteId),
    );
    final List<Widget> cards = [];
    var index = 0;
    while (index < notes.length) {
      // The note just spoken stays on its own card, under its Undo.
      final bool isJustSpoken = notes[index].id == savedNoteId;
      if (isJustSpoken) cards.add(const BotheringSavedBanner());
      final String? repeatedIdentity = isJustSpoken
          ? null
          : NoteLineItem.listForOneLine(notes[index])?.singleOrNull?.identity;
      var runEnd = index + 1;
      while (repeatedIdentity != null &&
          runEnd < notes.length &&
          notes[runEnd].id != savedNoteId &&
          NoteLineItem.listForOneLine(notes[runEnd])?.singleOrNull?.identity ==
              repeatedIdentity) {
        runEnd++;
      }
      if (runEnd - index == 1) {
        cards.add(noteCard(notes[index]));
      } else {
        cards.add(
          RepeatedItemNotesCard(
            notes: notes.sublist(index, runEnd),
            onNoteActivated: navigateToView,
            onNoteDeletionRequested: _confirmAndDeleteNote,
          ),
        );
      }
      index = runEnd;
    }
    return cards;
  }

  Widget groupHeader(DateTime date, int count) {
    return ESectionHeader(
      title: _todayYesterdayOrWeekdayDate(date),
      subtitle: '$count note${count == 1 ? '' : 's'}',
    );
  }

  Widget noteCard(HealthNote note) {
    return Dismissible(
      key: Key(note.id),
      direction: DismissDirection.endToStart,
      background: noteDismissBackground(),
      confirmDismiss: (direction) =>
          AppAlertDialogs.confirmDeletingNote(context, note),
      onDismissed: (direction) =>
          ref.read(healthNotesProvider.notifier).deleteNote(note.id),
      child: HealthNoteCard(note: note, onTap: () => navigateToView(note)),
    );
  }

  Widget noteDismissBackground() {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: ELayout.spaceLg,
        vertical: ELayout.spaceXs,
      ),
      decoration: BoxDecoration(
        color: EColors.danger,
        borderRadius: ELayout.borderRadiusMd,
      ),
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: ELayout.spaceXl),
      child: const Icon(Icons.delete, color: Colors.white, size: 30),
    );
  }

  String _todayYesterdayOrWeekdayDate(DateTime date) {
    final now = clock.now();
    final today = now.startOfDay;
    final yesterday = today.shiftedByDays(-1);
    final groupDate = date.startOfDay;
    final formattedDate = date.monthDayCaption;

    if (groupDate == today) {
      return 'Today ($formattedDate)';
    } else if (groupDate == yesterday) {
      return 'Yesterday ($formattedDate)';
    } else {
      return date.weekdayDateOmittingCurrentYear;
    }
  }
}
