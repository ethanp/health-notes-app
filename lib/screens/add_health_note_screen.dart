import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health/providers/health_notes_provider.dart';
import 'package:health/widgets/app_dialogs.dart';
import 'package:health/widgets/health_note_form_fields.dart';
import 'package:health/widgets/health_notes_page.dart';

/// Blank Add Health Note form. Opened by the Notes tab's add buttons and the
/// home screen "+ Note" quick action; editing a saved note happens in
/// HealthNoteViewScreen.
class const AddHealthNoteScreen() extends ConsumerStatefulWidget {
  static Future<void> show(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AddHealthNoteScreen()),
    );
  }

  @override
  ConsumerState<AddHealthNoteScreen> createState() =>
      _AddHealthNoteScreenState();
}

class _AddHealthNoteScreenState() extends ConsumerState<AddHealthNoteScreen> {
  final _formKey = GlobalKey<FormState>();
  final _formFieldsKey = GlobalKey<HealthNoteFormFieldsState>();
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return HealthNotesPage(
      title: 'Add Health Note',
      leading: TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      actions: [
        if (_isLoading)
          const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        else
          TextButton(onPressed: saveNote, child: const Text('Save')),
      ],
      body: Form(
        key: _formKey,
        child: HealthNoteFormFields(
          key: _formFieldsKey,
          note: null,
          isEditable: true,
        ),
      ),
    );
  }

  Future<void> saveNote() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final formFieldsState = _formFieldsKey.currentState;
      if (formFieldsState == null) return;

      await ref
          .read(healthNotesProvider.notifier)
          .addNote(
            dateTime: formFieldsState.currentDateTime,
            symptomsList: formFieldsState.currentSymptoms,
            drugDoses: formFieldsState.currentDrugDoses,
            appliedTools: formFieldsState.currentAppliedTools,
            notes: formFieldsState.currentNotes.trim(),
          );

      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AppAlertDialogs.error(
            title: 'Error',
            content: 'Failed to save note: $e',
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
