import 'package:ethan_sync/ethan_sync.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_ui/testing.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:health/models/drug_dose.dart';
import 'package:health/models/drug_name.dart';
import 'package:health/models/health_note.dart';
import 'package:health/models/symptom.dart';
import 'package:health/providers/health_notes_provider.dart';
import 'package:health/providers/sync_provider.dart';
import 'package:health/screens/health_notes_home_page.dart';

void main() {
  testWidgets('the notes list ends above the tab bar', (tester) async {
    EScreenFixture.ethansIphone.apply(tester);
    try {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            healthNotesProvider.overrideWith(_AMonthOfNotes.new),
            connectivityStatusProvider.overrideWithValue(true),
            syncProvider.overrideWithValue(false),
            syncStatusDetailsProvider.overrideWithValue(
              SyncStatusDetails(
                phase: SyncPhase.synced,
                caption: 'Synced',
                connected: true,
              ),
            ),
          ],
          child: MaterialApp(
            theme: ETheme.material3Dark,
            home: const EMainTabScreen(
              tabs: [
                EMainTab(
                  icon: Icons.note_alt,
                  label: 'Notes',
                  screen: HealthNotesHomePage(),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectPageEndClearsBottomBar(tester);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}

class _AMonthOfNotes() extends HealthNotesNotifier {
  @override
  Future<List<HealthNote>> build() async => [
    for (var day = 1; day <= 28; day++)
      HealthNote(
        id: 'note-$day',
        dateTime: DateTime(2026, 9, day, 8),
        symptomsList: const [
          Symptom(majorComponent: 'Fatigue', severityLevel: 2),
        ],
        drugDoses: const [],
        notes: 'Note $day',
        createdAt: DateTime(2026, 9, day, 8),
      ),
  ];
}
