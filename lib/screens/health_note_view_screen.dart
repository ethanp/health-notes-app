import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health/models/health_note.dart';
import 'package:health/providers/health_notes_provider.dart';
import 'package:health/widgets/app_dialogs.dart';
import 'package:health/widgets/health_note_form_fields.dart';
import 'package:health/widgets/health_notes_page.dart';
import 'package:health/widgets/sync_status_widget.dart';

class const HealthNoteViewScreen({required final HealthNote note})
    extends ConsumerStatefulWidget {
  @override
  ConsumerState<HealthNoteViewScreen> createState() =>
      _HealthNoteViewScreenState();
}

class _HealthNoteViewScreenState() extends ConsumerState<HealthNoteViewScreen> {
  bool _isEditing = false;
  bool _isLoading = false;
  final _formFieldsKey = GlobalKey<HealthNoteFormFieldsState>();

  /// The note as last saved. [widget.note] is only the note as it was when
  /// this screen opened, so both viewing and editing read this instead.
  HealthNote get _latestNote {
    final List<HealthNote> savedNotes =
        ref.watch(healthNotesProvider).value ?? const [];
    return savedNotes.firstWhere(
      (savedNote) => savedNote.id == widget.note.id,
      orElse: () => widget.note,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isEditing) {
      return HealthNotesPage(
        title: 'Edit Note',
        leading: TextButton(onPressed: cancelEdit, child: const Text('Cancel')),
        actions: [
          if (_isLoading)
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            TextButton(onPressed: saveChanges, child: const Text('Save')),
          _deleteButton(),
        ],
        body: HealthNoteFormFields(
          key: _formFieldsKey,
          note: _latestNote,
          isEditable: true,
        ),
      );
    }

    return HealthNotesPage(
      title: 'Health Note',
      actions: [
        IconButton(
          tooltip: 'Edit',
          onPressed: toggleEditMode,
          icon: const Icon(Icons.edit_outlined),
        ),
        _deleteButton(),
      ],
      body: viewMode(),
    );
  }

  Widget _deleteButton() {
    return IconButton(
      tooltip: 'Delete',
      onPressed: _confirmAndDeleteNote,
      icon: Icon(Icons.delete_outline, color: EColors.danger),
    );
  }

  Future<void> _confirmAndDeleteNote() async {
    final NavigatorState navigator = Navigator.of(context);
    final HealthNotesNotifier healthNotesNotifier = ref.read(
      healthNotesProvider.notifier,
    );
    final bool isConfirmed = await AppAlertDialogs.confirmDeletingNote(
      context,
      _latestNote,
    );
    if (!isConfirmed) return;
    await healthNotesNotifier.deleteNote(widget.note.id);
    navigator.pop();
  }

  Widget viewMode() {
    final notesAsync = ref.watch(healthNotesProvider);

    return notesAsync.when(
      skipLoadingOnReload: true,
      data: (notes) =>
          HealthNoteFormFields(note: _latestNote, isEditable: false),
      loading: () =>
          const SyncStatusWidget.loading(message: 'Loading note data...'),
      error: (error, stack) =>
          Center(child: Text('Error loading note: $error', style: EText.error)),
    );
  }

  void toggleEditMode() {
    setState(() {
      _isEditing = true;
    });
  }

  void cancelEdit() {
    setState(() {
      _isEditing = false;
    });
  }

  Future<void> saveChanges() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final formFieldsState = _formFieldsKey.currentState;
      if (formFieldsState == null) return;

      await ref
          .read(healthNotesProvider.notifier)
          .updateNote(
            id: widget.note.id,
            dateTime: formFieldsState.currentDateTime,
            symptomsList: formFieldsState.currentSymptoms,
            drugDoses: formFieldsState.currentDrugDoses,
            appliedTools: formFieldsState.currentAppliedTools,
            notes: formFieldsState.currentNotes.trim(),
          );

      if (mounted) {
        setState(() {
          _isEditing = false;
        });
      }
    } catch (e) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AppAlertDialogs.error(
            title: 'Error',
            content: 'Failed to update note: $e',
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}
