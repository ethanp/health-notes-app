import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:health/models/health_note.dart';
import 'package:health/screens/health_note_view_screen.dart';
import 'package:health/utils/health_date_format.dart';
import 'package:intl/intl.dart';

/// Lists that day's notes and opens [HealthNoteViewScreen] for the chosen note.
///
/// For dates with no notes, use [showDateInfoDialog] instead.
void showNoteDateDialog({
  required BuildContext context,
  required DateTime date,
  required List<HealthNote> notes,
  Widget? summary,
  required Widget Function(HealthNote note) noteLabelBuilder,
}) {
  showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (dialogContext) => AlertDialog(
      title: Text(date.weekdayMonthDayYear),
      content: summary,
      actions: [
        ...notes.map(
          (note) => TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              if (context.mounted) {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => HealthNoteViewScreen(note: note),
                  ),
                );
              }
            },
            child: noteLabelBuilder(note),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text('Close', style: TextStyle(color: EColors.danger)),
        ),
      ],
    ),
  );
}

/// Shows a simple informational dialog for a date with no linkable notes.
void showDateInfoDialog({
  required BuildContext context,
  required DateTime date,
  required String message,
}) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(date.weekdayMonthDayYear),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

class const AppAlertDialog({
  required final String title,
  final String? content,
  final Widget? contentWidget,
  required final List<AppAlertDialogAction> actions,
  final bool showCancelButton = false,
  final String? cancelText,
}) extends StatelessWidget {
  this
    : assert(
        content != null || contentWidget != null,
        'Either content or contentWidget must be provided',
      );

  @override
  Widget build(BuildContext context) {
    final allActions = <Widget>[
      ...actions.map(
        (action) => TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(
            action.text,
            style: action.isDestructive
                ? const TextStyle(color: EColors.danger)
                : null,
          ),
        ),
      ),
      if (showCancelButton)
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(cancelText ?? 'Cancel'),
        ),
    ];

    return AlertDialog(
      title: Text(title),
      content: contentWidget ?? (content != null ? Text(content!) : null),
      actions: allActions,
    );
  }
}

class const AppAlertDialogAction({
  required final String text,
  final bool isDestructive = false,
});

class AppAlertDialogs() {
  static AppAlertDialog confirmDestructive({
    required String title,
    required String content,
    String confirmText = 'Confirm',
    String cancelText = 'Cancel',
    bool isDestructive = true,
  }) {
    return AppAlertDialog(
      title: title,
      content: content,
      showCancelButton: true,
      cancelText: cancelText,
      actions: [
        AppAlertDialogAction(text: confirmText, isDestructive: isDestructive),
      ],
    );
  }

  /// Asks whether to delete [note]; true only when the user confirms.
  static Future<bool> confirmDeletingNote(
    BuildContext context,
    HealthNote note,
  ) async {
    return await showDialog<bool>(
          context: context,
          builder: (_) => confirmDestructive(
            title: 'Delete Note',
            content:
                'Are you sure you want to delete this note from ${DateFormat('M/d/yyyy').format(note.dateTime)}?',
            confirmText: 'Delete',
          ),
        ) ??
        false;
  }

  static AppAlertDialog error({
    required String title,
    required String content,
    String okText = 'OK',
  }) {
    return AppAlertDialog(
      title: title,
      content: content,
      actions: [AppAlertDialogAction(text: okText)],
    );
  }

  static AppAlertDialog success({
    required String title,
    required String content,
    String okText = 'OK',
  }) {
    return AppAlertDialog(
      title: title,
      content: content,
      actions: [AppAlertDialogAction(text: okText)],
    );
  }

  static AppAlertDialog custom({
    required String title,
    String? content,
    Widget? contentWidget,
    required List<AppAlertDialogAction> actions,
    bool showCancelButton = false,
    String? cancelText,
  }) {
    return AppAlertDialog(
      title: title,
      content: content,
      contentWidget: contentWidget,
      actions: actions,
      showCancelButton: showCancelButton,
      cancelText: cancelText,
    );
  }
}
