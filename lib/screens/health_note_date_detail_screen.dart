import 'package:health/app_identity.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health/models/health_note.dart';
import 'package:health/providers/health_notes_provider.dart';
import 'package:health/screens/health_note_view_screen.dart';
import 'package:health/utils/health_date_format.dart';
import 'package:health/utils/note_filter_utils.dart';
import 'package:health/widgets/health_note_card.dart';
import 'package:health/widgets/health_notes_page.dart';

class const HealthNoteDateDetailScreen({required final DateTime date})
    extends ConsumerWidget {
  /// Read from the provider on every build, so an edited or deleted note
  /// updates (or leaves) this list when its screen closes.
  List<HealthNote> notesForDate(WidgetRef ref) {
    final List<HealthNote> savedNotes =
        ref.watch(healthNotesProvider).value ?? const [];
    return NoteFilterUtils.sortByDateDescending(
      savedNotes
          .where((note) => note.dateTime.sameDayAs(date.startOfDay))
          .toList(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filteredNotes = notesForDate(ref);

    return HealthNotesPage(
      title: AppIdentity.displayName,
      body: Column(
        children: [
          dateHeader(context),
          Expanded(
            child: filteredNotes.isEmpty
                ? emptyState()
                : notesList(context, filteredNotes),
          ),
        ],
      ),
    );
  }

  Widget dateHeader(BuildContext context) {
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
          Text(date.weekdayMonthDayYear, style: EText.sectionTitle),
          IconButton(
            tooltip: 'Close',
            onPressed: () => Navigator.of(context).pop(),
            icon: Icon(Icons.close, color: EColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget notesList(BuildContext context, List<HealthNote> filteredNotes) {
    return ListView.builder(
      padding: ELayout.pagePadding.plusBottomInset(context),
      itemCount: filteredNotes.length,
      itemBuilder: (context, index) {
        final note = filteredNotes[index];
        return HealthNoteCard(
          note: note,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => HealthNoteViewScreen(note: note),
            ),
          ),
        );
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
            Text('No notes for this date', style: EText.body.medium.primary),
            ELayout.vSpace.sm,
            Text(
              'Notes will appear here when you add them',
              style: EText.body.small.secondary,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
