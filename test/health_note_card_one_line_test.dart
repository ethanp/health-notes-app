import 'package:flutter_test/flutter_test.dart';
import 'package:health/models/applied_tool.dart';
import 'package:health/models/drug_dose.dart';
import 'package:health/models/drug_name.dart';
import 'package:health/models/health_note.dart';
import 'package:health/widgets/health_note_card.dart';
import 'package:material_ui/material_ui.dart';

HealthNote _noteWith({
  List<DrugDose> drugDoses = const [],
  List<AppliedTool> appliedTools = const [],
  String notes = '',
}) => HealthNote(
  id: 'note',
  dateTime: DateTime(2026, 12, 8, 19, 1),
  drugDoses: drugDoses,
  appliedTools: appliedTools,
  notes: notes,
  createdAt: DateTime(2026, 12, 8),
);

Future<double> _pumpCardHeight(WidgetTester tester, HealthNote note) async {
  await tester.binding.setSurfaceSize(const Size(390, 800));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.topCenter,
          child: HealthNoteCard(note: note, onTap: () {}),
        ),
      ),
    ),
  );
  return tester.getSize(find.byType(HealthNoteCard)).height;
}

void main() {
  const shortDose = DrugDose(name: DrugName('Aspirin'), dosage: 1, unit: 'mg');
  const longDose = DrugDose(
    name: DrugName('Dextroamphetamine saccharate'),
    dosage: 20,
    unit: 'mg',
  );
  const sinusRinse = AppliedTool(toolId: 'rinse', toolName: 'Sinus rinse');

  testWidgets('a medication and a tool that fit share one line', (
    tester,
  ) async {
    final double oneLineHeight = await _pumpCardHeight(
      tester,
      _noteWith(drugDoses: const [shortDose], appliedTools: const []),
    );
    final double bothHeight = await _pumpCardHeight(
      tester,
      _noteWith(
        drugDoses: const [shortDose],
        appliedTools: const [AppliedTool(toolId: 'ice', toolName: 'Ice')],
      ),
    );
    expect(bothHeight, oneLineHeight);
  });

  testWidgets('items that cannot fit together stack under the time', (
    tester,
  ) async {
    final double oneLineHeight = await _pumpCardHeight(
      tester,
      _noteWith(drugDoses: const [shortDose]),
    );
    final double stackedHeight = await _pumpCardHeight(
      tester,
      _noteWith(
        drugDoses: const [longDose, shortDose],
        appliedTools: const [sinusRinse],
      ),
    );
    expect(stackedHeight, greaterThan(oneLineHeight));
  });

  testWidgets('a note with general notes is never a one-liner', (tester) async {
    final double oneLineHeight = await _pumpCardHeight(
      tester,
      _noteWith(drugDoses: const [shortDose]),
    );
    final double withNotesHeight = await _pumpCardHeight(
      tester,
      _noteWith(drugDoses: const [shortDose], notes: 'felt fine'),
    );
    expect(withNotesHeight, greaterThan(oneLineHeight));
  });
}
