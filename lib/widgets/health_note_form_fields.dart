import 'package:clock/clock.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health/models/applied_tool.dart';
import 'package:health/models/drug_dose.dart';
import 'package:health/models/drug_name.dart';
import 'package:health/models/health_note.dart';
import 'package:health/models/health_tool.dart';
import 'package:health/models/medication_schedule.dart';
import 'package:health/models/symptom.dart';
import 'package:health/providers/health_notes_provider.dart';
import 'package:health/providers/medication_schedules_provider.dart';
import 'package:health/screens/medication_schedules_screen.dart';
import 'package:health/widgets/health_note_form/add_entry_tiles.dart';
import 'package:health/widgets/health_note_form/applied_tools_section.dart';
import 'package:health/widgets/health_note_form/date_time_section.dart';
import 'package:health/widgets/health_note_form/form_controllers.dart';
import 'package:health/widgets/health_note_form/general_notes_section.dart';
import 'package:health/widgets/health_note_form/medications_section.dart';
import 'package:health/widgets/health_note_form/symptoms_section.dart';

class const HealthNoteFormFields({
  super.key,
  final HealthNote? note,
  required final bool isEditable,
  final Function(DateTime)? onDateTimeChanged,
  final Function(String)? onNotesChanged,
  final Function(List<DrugDose>)? onDrugDosesChanged,
}) extends ConsumerStatefulWidget {
  @override
  ConsumerState<HealthNoteFormFields> createState() =>
      HealthNoteFormFieldsState();
}

class HealthNoteFormFieldsState() extends ConsumerState<HealthNoteFormFields> {
  TextEditingController? _notesController;
  late DateTime _selectedDateTime;
  late List<DrugDose> _drugDoses;
  late List<Symptom> _symptoms;
  late List<AppliedTool> _appliedTools;
  Map<int, DrugDoseControllers> _drugDoseControllers = {};
  Map<int, SymptomControllers> _symptomControllers = {};
  Map<int, TextEditingController> _appliedToolNoteControllers = {};

  @override
  void initState() {
    super.initState();
    initializeControllers();
  }

  @override
  void didUpdateWidget(HealthNoteFormFields oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.note?.id != widget.note?.id ||
        oldWidget.note?.dateTime != widget.note?.dateTime ||
        oldWidget.note?.notes != widget.note?.notes ||
        !_areListsEqual(
          oldWidget.note?.drugDoses ?? [],
          widget.note?.drugDoses ?? [],
        ) ||
        !_areSymptomListsEqual(
          oldWidget.note?.symptomsList ?? [],
          widget.note?.symptomsList ?? [],
        )) {
      initializeControllers();
    }
  }

  bool _areListsEqual(List<DrugDose> list1, List<DrugDose> list2) {
    if (list1.length != list2.length) return false;
    return list1.asMap().entries.every((entry) {
      final i = entry.key;
      final dose1 = entry.value;
      final dose2 = list2[i];
      return dose1.name == dose2.name &&
          dose1.dosage == dose2.dosage &&
          dose1.unit == dose2.unit &&
          dose1.note == dose2.note &&
          dose1.fromSchedule == dose2.fromSchedule;
    });
  }

  bool _areSymptomListsEqual(List<Symptom> list1, List<Symptom> list2) {
    if (list1.length != list2.length) return false;
    return list1.asMap().entries.every((entry) {
      final i = entry.key;
      final symptom1 = entry.value;
      final symptom2 = list2[i];
      return symptom1.majorComponent == symptom2.majorComponent &&
          symptom1.minorComponent == symptom2.minorComponent &&
          symptom1.severityLevel == symptom2.severityLevel;
    });
  }

  void initializeControllers() {
    _notesController?.dispose();
    if (_drugDoseControllers.isNotEmpty) {
      _drugDoseControllers.values.forEach(
        (controllers) => controllers.dispose(),
      );
    }
    if (_symptomControllers.isNotEmpty) {
      _symptomControllers.values.forEach(
        (controllers) => controllers.dispose(),
      );
    }

    _drugDoseControllers.clear();
    _symptomControllers.clear();

    if (widget.note != null) {
      final note = widget.note!;
      _notesController = TextEditingController(text: note.notes);
      _selectedDateTime = note.dateTime;
      _drugDoses = List.from(note.drugDoses);
      _symptoms = List.from(note.symptomsList);
      _appliedTools = List.from(note.appliedTools);
    } else {
      _notesController = TextEditingController();
      _selectedDateTime = clock.now();
      _drugDoses = <DrugDose>[];
      _symptoms = <Symptom>[];
      _appliedTools = <AppliedTool>[];
    }

    _drugDoseControllers = _drugDoses.asMap().map(
      (key, value) => MapEntry(key, DrugDoseControllers(value)),
    );
    _symptomControllers = _symptoms.asMap().map(
      (key, value) => MapEntry(key, SymptomControllers(value)),
    );

    _appliedToolNoteControllers = _appliedTools.asMap().map(
      (key, value) => MapEntry(key, TextEditingController(text: value.note)),
    );
  }

  @override
  void dispose() {
    _notesController?.dispose();
    _drugDoseControllers.values.forEach((controllers) => controllers.dispose());
    _symptomControllers.values.forEach((controllers) => controllers.dispose());
    _appliedToolNoteControllers.values.forEach((c) => c.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final schedules = ref.watch(medicationSchedulesProvider);
    final notes = ref.watch(healthNotesProvider);
    final waiting = DosesWaitingForNote.forDraft(
      schedules: schedules.when(
        skipLoadingOnReload: true,
        data: (data) => data,
        loading: () => const [],
        error: (_, _) => const [],
      ),
      day: _selectedDateTime,
      notes: notes.when(
        skipLoadingOnReload: true,
        data: (data) => data,
        loading: () => const [],
        error: (_, _) => const [],
      ),
      draftDoses: _drugDoses,
      excludingNoteId: widget.note?.id,
    );

    final List<Widget> blocks = [
      DateTimeSection(
        isEditable: widget.isEditable,
        selectedDateTime: _selectedDateTime,
        onDateTimeChanged: (newDateTime) {
          setState(() => _selectedDateTime = newDateTime);
          widget.onDateTimeChanged?.call(newDateTime);
        },
      ),
      if (widget.isEditable)
        AddEntryTiles(
          symptoms: _symptoms,
          drugDoses: _drugDoses,
          appliedTools: _appliedTools,
          dueOccurrences: waiting.waiting,
          nearestDue: waiting.nearestTo(_selectedDateTime),
          onBlankSymptomRequested: () => addSymptom(Symptom.empty),
          onSymptomSelected: addSymptom,
          onBlankDoseRequested: () => addDrugDose(DrugDose.empty),
          onDoseSelected: addDrugDose,
          onDueDoseSelected: (occurrence) => addDrugDose(occurrence.asDrugDose),
          onSchedulesRequested: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const MedicationSchedulesScreen(),
            ),
          ),
          onToolSelected: addAppliedToolFromHealthTool,
        ),
      if (_symptoms.isNotEmpty)
        SymptomsSection(
          isEditable: widget.isEditable,
          symptoms: _symptoms,
          controllers: _symptomControllers,
          onRemove: removeSymptom,
          onUpdate: updateSymptom,
        ),
      if (_drugDoses.isNotEmpty)
        MedicationsSection(
          isEditable: widget.isEditable,
          drugDoses: _drugDoses,
          controllers: _drugDoseControllers,
          onRemove: removeDrugDose,
          onUpdate: updateDrugDose,
        ),
      if (_appliedTools.isNotEmpty)
        AppliedToolsSection(
          isEditable: widget.isEditable,
          appliedTools: _appliedTools,
          noteControllers: _appliedToolNoteControllers,
          onRemove: removeAppliedTool,
          onUpdateNote: updateAppliedToolNote,
        ),
      if (widget.isEditable || _notesController!.text.isNotEmpty)
        GeneralNotesSection(
          isEditable: widget.isEditable,
          notesController: _notesController,
          onNotesChanged: widget.onNotesChanged,
        ),
    ];

    return EPageList(
      children: [
        ELayout.vSpace.sm,
        for (final block in blocks) ...[block, ELayout.vSpace.md],
        const SizedBox(height: 40),
      ],
    );
  }

  DateTime get currentDateTime => _selectedDateTime;
  List<Symptom> get currentSymptoms => _symptoms;
  String get currentNotes => _notesController?.text ?? '';
  List<DrugDose> get currentDrugDoses => _drugDoses;
  List<AppliedTool> get currentAppliedTools => _appliedTools;

  void addDrugDose(DrugDose dose) {
    setState(() {
      _drugDoseControllers[_drugDoses.length] = DrugDoseControllers(dose);
      _drugDoses.add(dose);
    });
    widget.onDrugDosesChanged?.call(_drugDoses);
  }

  void removeDrugDose(int index) {
    setState(() {
      _drugDoseControllers.values.forEach(
        (controllers) => controllers.dispose(),
      );
      _drugDoseControllers.clear();
      _drugDoses.removeAt(index);
      _drugDoseControllers = _drugDoses.asMap().map(
        (key, value) => MapEntry(key, DrugDoseControllers(value)),
      );
    });
    widget.onDrugDosesChanged?.call(_drugDoses);
  }

  void updateDrugDose(
    int index, {
    DrugName? name,
    double? dosage,
    String? unit,
    String? note,
  }) {
    setState(() {
      final currentDose = _drugDoses[index];
      _drugDoses[index] = currentDose.copyWith(
        name: name ?? currentDose.name,
        dosage: dosage ?? currentDose.dosage,
        unit: unit ?? currentDose.unit,
        note: note ?? currentDose.note,
      );
    });
    widget.onDrugDosesChanged?.call(_drugDoses);
  }

  void addSymptom(Symptom symptom) {
    setState(() {
      _symptomControllers[_symptoms.length] = SymptomControllers(symptom);
      _symptoms.add(symptom);
    });
  }

  void removeSymptom(int index) {
    setState(() {
      _symptomControllers.values.forEach(
        (controllers) => controllers.dispose(),
      );
      _symptomControllers.clear();

      _symptoms.removeAt(index);

      _symptomControllers = _symptoms.asMap().map(
        (key, value) => MapEntry(key, SymptomControllers(value)),
      );
    });
  }

  void updateSymptom(
    int index, {
    int? severityLevel,
    String? majorComponent,
    String? minorComponent,
    String? additionalNotes,
    String? conditionId,
  }) {
    setState(() {
      final currentSymptom = _symptoms[index];
      _symptoms[index] = Symptom(
        severityLevel: severityLevel ?? currentSymptom.severityLevel,
        majorComponent: majorComponent ?? currentSymptom.majorComponent,
        minorComponent: minorComponent ?? currentSymptom.minorComponent,
        additionalNotes: additionalNotes ?? currentSymptom.additionalNotes,
        conditionId: conditionId ?? currentSymptom.conditionId,
      );
    });
  }

  void addAppliedToolFromHealthTool(HealthTool t) {
    setState(() {
      _appliedTools.add(AppliedTool(toolId: t.id, toolName: t.name, note: ''));
      _appliedToolNoteControllers[_appliedTools.length - 1] =
          TextEditingController(text: '');
    });
  }

  void removeAppliedTool(int index) {
    setState(() {
      // In list order, so that each later tool keeps the field with its note.
      final List<TextEditingController> noteControllers = [
        for (var position = 0; position < _appliedTools.length; position++)
          _appliedToolNoteControllers[position]!,
      ];
      noteControllers.removeAt(index).dispose();
      _appliedTools.removeAt(index);
      _appliedToolNoteControllers = {...noteControllers.asMap()};
    });
  }

  void updateAppliedToolNote(int index, String value) {
    setState(() {
      final appliedTool = _appliedTools[index];
      _appliedTools[index] = appliedTool.copyWith(note: value);
    });
  }
}
