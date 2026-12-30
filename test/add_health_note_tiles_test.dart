import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_ui/testing.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health/models/applied_tool.dart';
import 'package:health/models/condition.dart';
import 'package:health/models/drug_dose.dart';
import 'package:health/models/drug_name.dart';
import 'package:health/models/health_note.dart';
import 'package:health/models/health_tool.dart';
import 'package:health/models/medication_schedule.dart';
import 'package:health/models/symptom.dart';
import 'package:health/providers/conditions_provider.dart';
import 'package:health/providers/health_notes_provider.dart';
import 'package:health/providers/health_tools_provider.dart';
import 'package:health/providers/medication_schedules_provider.dart';
import 'package:health/widgets/health_note_form_fields.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final formKey = GlobalKey<HealthNoteFormFieldsState>();

  Future<void> showBlankNote(WidgetTester tester) async {
    EScreenFixture.ethansIphone.apply(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          healthNotesProvider.overrideWith(_OneEarlierNote.new),
          healthToolsProvider.overrideWith(_OneTool.new),
          medicationSchedulesProvider.overrideWith(_NoSchedules.new),
          conditionsProvider.overrideWith(_NoConditions.new),
        ],
        child: MaterialApp(
          theme: ETheme.material3Dark,
          home: Scaffold(
            body: HealthNoteFormFields(key: formKey, isEditable: true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a section appears only once it holds an entry', (tester) async {
    await showBlankNote(tester);
    expect(find.text('SYMPTOMS'), findsNothing);
    expect(find.text('MEDICATIONS'), findsNothing);
    expect(find.text('APPLIED TOOLS'), findsNothing);

    await tester.tap(find.text('Symptom'));
    await tester.pumpAndSettle();
    expect(find.text('SYMPTOMS'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove symptom'));
    await tester.pumpAndSettle();
    expect(find.text('SYMPTOMS'), findsNothing);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('empty notes take one line until they are written in', (
    tester,
  ) async {
    await showBlankNote(tester);
    Finder notesField() => find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.hintText == 'How are you feeling?',
    );
    expect(notesField(), findsNothing);

    await tester.tap(find.text('NOTES'));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);

    // Left empty, it folds away again.
    await tester.tapAt(
      tester.getBottomLeft(find.byType(HealthNoteFormFields)) +
          const Offset(20, -20),
    );
    await tester.pumpAndSettle();
    expect(notesField(), findsNothing);
    expect(tester.testTextInput.isVisible, isFalse);

    // Written in, it stays open after the keyboard leaves.
    await tester.tap(find.text('NOTES'));
    await tester.pumpAndSettle();
    await tester.enterText(notesField(), 'slept badly');
    FocusManager.instance.primaryFocus!.unfocus();
    await tester.pumpAndSettle();
    expect(notesField(), findsOneWidget);
    expect(formKey.currentState!.currentNotes, 'slept badly');
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('every entry offers a note that takes room only once asked for', (
    tester,
  ) async {
    await showBlankNote(tester);
    final HealthNoteFormFieldsState draft = formKey.currentState!;
    for (final shortcutName in ['Headache', 'Magnesium', 'Heat pad']) {
      await tester.tap(find.text(shortcutName));
      await tester.pumpAndSettle();
    }
    Finder noteFields() => find.byWidgetPredicate(
      (widget) => widget is TextField && widget.decoration?.labelText == 'NOTE',
    );
    expect(noteFields(), findsNothing);

    Future<void> openFirstNote() async {
      await tester.ensureVisible(find.text('Note').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Note').first);
      await tester.pumpAndSettle();
    }

    // Left empty, it folds away again.
    await openFirstNote();
    expect(tester.testTextInput.isVisible, isTrue);
    FocusManager.instance.primaryFocus!.unfocus();
    await tester.pumpAndSettle();
    expect(noteFields(), findsNothing);
    expect(find.text('Note'), findsNWidgets(3));

    for (final (position, note) in [
      'behind the eyes',
      'with food',
      'on the neck',
    ].indexed) {
      await openFirstNote();
      await tester.enterText(noteFields().at(position), note);
      await tester.pumpAndSettle();
    }
    expect(draft.currentSymptoms.single.additionalNotes, 'behind the eyes');
    expect(draft.currentDrugDoses.single.note, 'with food');
    expect(draft.currentAppliedTools.single.note, 'on the neck');

    // Erasing a note to retype it keeps the field under the cursor.
    await tester.ensureVisible(noteFields().at(1));
    await tester.enterText(noteFields().at(1), '');
    await tester.pumpAndSettle();
    expect(noteFields(), findsNWidgets(3));

    // Editing the dose itself keeps its note.
    draft.updateDrugDose(0, dosage: 400);
    await tester.enterText(noteFields().at(1), 'after lunch');
    draft.updateDrugDose(0, dosage: 200);
    expect(draft.currentDrugDoses.single.note, 'after lunch');
    expect(
      DrugDose.fromJson(draft.currentDrugDoses.single.toJson()).note,
      'after lunch',
    );
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('each shortcut adds its entry exactly once', (tester) async {
    await showBlankNote(tester);
    for (final shortcutName in ['Headache', 'Magnesium', 'Heat pad']) {
      await tester.tap(find.text(shortcutName));
      await tester.pumpAndSettle();
      await tester.tap(find.text('✓ $shortcutName'));
      await tester.pumpAndSettle();
    }

    final HealthNoteFormFieldsState draft = formKey.currentState!;
    expect(draft.currentSymptoms.single.minorComponent, 'temples');
    expect(draft.currentSymptoms.single.severityLevel, 4);
    expect(draft.currentDrugDoses.single.dosage, 200);
    expect(draft.currentAppliedTools.single.toolName, 'Heat pad');
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('removing a tool leaves every other tool with its own note', (
    tester,
  ) async {
    await showBlankNote(tester);
    final HealthNoteFormFieldsState draft = formKey.currentState!;
    for (final toolName in ['Cold pack', 'Foam roller', 'Wrist brace']) {
      draft.addAppliedToolFromHealthTool(
        HealthTool(
          id: toolName,
          name: toolName,
          description: 'Comfort',
          categoryId: 'comfort',
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        ),
      );
    }
    await tester.pumpAndSettle();
    Finder noteFields() => find.byWidgetPredicate(
      (widget) => widget is TextField && widget.decoration?.labelText == 'NOTE',
    );
    for (final (position, note) in ['ten minutes', 'calves', 'left'].indexed) {
      // Each written note drops its button, so the next tool's is first.
      await tester.ensureVisible(find.text('Note').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Note').first);
      await tester.pumpAndSettle();
      await tester.enterText(noteFields().at(position), note);
      await tester.pumpAndSettle();
    }

    await tester.ensureVisible(find.byTooltip('Remove tool').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Remove tool').first);
    await tester.pumpAndSettle();

    expect(
      tester
          .widgetList<TextField>(noteFields())
          .map((field) => field.controller!.text),
      ['calves', 'left'],
    );
    debugDefaultTargetPlatformOverride = null;
  });
}

class _OneEarlierNote() extends HealthNotesNotifier {
  @override
  Future<List<HealthNote>> build() async => [
    HealthNote(
      id: 'earlier',
      dateTime: DateTime(2026, 9, 12, 8),
      symptomsList: const [
        Symptom(
          majorComponent: 'Headache',
          minorComponent: 'temples',
          severityLevel: 4,
        ),
      ],
      drugDoses: const [
        DrugDose(name: DrugName('Magnesium'), dosage: 200, unit: 'mg'),
      ],
      appliedTools: const [
        AppliedTool(toolId: 'heat', toolName: 'Heat pad', note: ''),
      ],
      createdAt: DateTime(2026, 9, 12, 8),
    ),
  ];
}

class _OneTool() extends HealthToolsNotifier {
  @override
  Future<List<HealthTool>> build() async => [
    HealthTool(
      id: 'heat',
      name: 'Heat pad',
      description: 'Warmth',
      categoryId: 'comfort',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    ),
  ];
}

class _NoSchedules() extends MedicationSchedulesNotifier {
  @override
  Future<List<MedicationSchedule>> build() async => [];
}

class _NoConditions() extends ConditionsNotifier {
  @override
  Future<List<Condition>> build() async => [];
}
