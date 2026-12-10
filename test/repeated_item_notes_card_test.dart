import 'package:flutter_test/flutter_test.dart';
import 'package:health/models/drug_dose.dart';
import 'package:health/models/drug_name.dart';
import 'package:health/models/health_note.dart';
import 'package:health/utils/health_date_format.dart';
import 'package:health/widgets/note_line_item.dart';
import 'package:health/widgets/repeated_item_notes_card.dart';
import 'package:material_ui/material_ui.dart';

HealthNote _vapeNoteAt(int hour, double puffs) => HealthNote(
  id: 'vape-$hour',
  dateTime: DateTime(2026, 12, 8, hour),
  drugDoses: [
    DrugDose(name: const DrugName('vape'), dosage: puffs, unit: 'puff'),
  ],
  createdAt: DateTime(2026, 12, 8),
);

void main() {
  test('logs of one medication at different doses share an identity', () {
    final List<NoteLineItem> threePuffs = NoteLineItem.listForOneLine(
      _vapeNoteAt(9, 3),
    )!;
    final List<NoteLineItem> onePuff = NoteLineItem.listForOneLine(
      _vapeNoteAt(13, 1),
    )!;
    expect(threePuffs.single.identity, onePuff.single.identity);
  });

  testWidgets('starts collapsed to the time span, name and total dose', (
    tester,
  ) async {
    final List<HealthNote> notes = [_vapeNoteAt(19, 2), _vapeNoteAt(13, 1)];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RepeatedItemNotesCard(
            notes: notes,
            onNoteActivated: (_) {},
            onNoteDeletionRequested: (_) {},
          ),
        ),
      ),
    );
    expect(find.text('1:00 PM – 7:00 PM'), findsOneWidget);
    expect(find.text('3puff'), findsOneWidget);
    expect(find.text('2puff'), findsNothing);

    await tester.tap(find.text('vape'));
    await tester.pump();
    expect(find.text('2puff'), findsOneWidget);
    expect(find.text('1puff'), findsOneWidget);

    await tester.tapAt(
      tester.getTopRight(find.byType(RepeatedItemNotesCard)) +
          const Offset(-20, 20),
    );
    await tester.pump();
    expect(find.text('2puff'), findsNothing);
    expect(find.text('3puff'), findsOneWidget);
  });

  testWidgets(
    'tapping a time opens that note and long-pressing asks to delete it',
    (tester) async {
      final List<HealthNote> notes = [_vapeNoteAt(19, 2), _vapeNoteAt(13, 1)];
      final List<HealthNote> opened = [];
      final List<HealthNote> deletionRequested = [];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RepeatedItemNotesCard(
              notes: notes,
              onNoteActivated: opened.add,
              onNoteDeletionRequested: deletionRequested.add,
            ),
          ),
        ),
      );

      expect(find.text('3puff'), findsOneWidget);
      await tester.tap(find.text('vape'));
      await tester.pump();
      expect(find.text('vape'), findsOneWidget);
      await tester.tap(find.text(notes.last.dateTime.hourMinuteAmPm));
      expect(opened, [notes.last]);
      expect(deletionRequested, isEmpty);

      await tester.longPress(find.text(notes.first.dateTime.hourMinuteAmPm));
      expect(deletionRequested, [notes.first]);
      expect(opened, [notes.last]);
    },
  );
}
