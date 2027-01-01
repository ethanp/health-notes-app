import 'package:ethan_sync/ethan_sync.dart';
import 'package:ethan_ui/testing.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health/bothering/dictation.dart';
import 'package:health/bothering/own_words_reader.dart';
import 'package:health/models/condition.dart';
import 'package:health/models/health_note.dart';
import 'package:health/models/symptom.dart';
import 'package:health/providers/conditions_provider.dart';
import 'package:health/providers/health_notes_provider.dart';
import 'package:health/providers/sync_provider.dart';
import 'package:health/screens/health_notes_home_page.dart';

void main() {
  testWidgetsAtScreenshotMoment('says, saves, undoes and keeps unread words', (
    tester,
  ) async {
    final dictation = _SpokenByTheTest();
    final notes = _NotesInMemory([
      _note('yesterday', 1, [
        const Symptom(
          majorComponent: 'Neck',
          minorComponent: 'Right side',
          severityLevel: 3,
        ),
        const Symptom(majorComponent: 'Ankle', severityLevel: 5),
      ]),
    ]);

    await ERenderedScreen.show(
      tester,
      home: const HealthNotesHomePage(),
      wrapApp: (app) => ProviderScope(
        overrides: [
          dictationProvider.overrideWithValue(dictation),
          ownWordsReaderProvider.overrideWithValue(_UnreachableReader()),
          healthNotesProvider.overrideWith(() => notes),
          conditionsProvider.overrideWith(_SoreAnkleCondition.new),
          hasCompletedFirstDownloadProvider.overrideWithValue(true),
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
        child: app,
      ),
      body: (rendered) async {
        await rendered.capture('1_asking');

        await tester.tap(find.byTooltip('Say what is bothering you'));
        dictation.say('symptom ankle sub symptom left');
        await rendered.settle();
        await rendered.capture('2_listening');

        dictation.say('symptom ankle sub symptom left score four');
        await tester.tap(find.byTooltip('Stop listening'));
        await rendered.settle();
        await rendered.capture('3_saved');
        final Symptom saved = notes.notes.first.symptomsList.single;
        expect(
          (saved.majorComponent, saved.minorComponent, saved.severityLevel),
          ('Ankle', 'Left', 4),
        );
        expect(saved.conditionId, 'ankle-condition');

        await tester.tap(find.text('Undo'));
        await rendered.settle();
        expect(notes.notes.map((note) => note.id), ['yesterday']);
        expect(find.text('Saved just now'), findsNothing);

        await tester.tap(find.byTooltip('Say what is bothering you'));
        await tester.pump();
        dictation.say('my knee has been grumbling since the stairs');
        await tester.tap(find.byTooltip('Stop listening'));
        await rendered.settle();
        await rendered.capture('4_not_saved');
        expect(
          find.text('my knee has been grumbling since the stairs'),
          findsOneWidget,
        );
        expect(notes.notes, hasLength(1));
        expect(
          find.textContaining('your home server did not answer'),
          findsOneWidget,
        );
        expect(find.text('Email to me'), findsNothing);
        await tester.tap(find.text('Discard'));
        await rendered.settle();

        // Yesterday's note is too old to join; one from 3 minutes ago is not.
        notes.log(
          HealthNote(
            id: 'logged-earlier',
            dateTime: screenshotMoment.subtract(const Duration(minutes: 3)),
            symptomsList: const [
              Symptom(majorComponent: 'Headache', severityLevel: 2),
            ],
            notes: 'Slept badly.',
            createdAt: screenshotMoment.subtract(const Duration(minutes: 3)),
          ),
        );
        await rendered.settle();
        await tester.tap(find.byTooltip('Say what is bothering you'));
        await tester.pump();
        dictation.say('symptom neck score 6');
        await tester.tap(find.byTooltip('Stop listening'));
        await rendered.settle();
        await rendered.capture('6_added_to_recent_note');
        expect(notes.notes, hasLength(2));
        expect(notes.named('logged-earlier').notes, 'Slept badly.');
        expect(
          notes
              .named('logged-earlier')
              .symptomsList
              .map((symptom) => symptom.majorComponent),
          ['Headache', 'Neck'],
        );

        await tester.tap(find.text('Undo'));
        await rendered.settle();
        expect(
          notes
              .named('logged-earlier')
              .symptomsList
              .map((symptom) => symptom.majorComponent),
          ['Headache'],
        );

        notes.clear();
        await rendered.settle();
        await rendered.capture('5_no_notes_yet');
        expect(find.text('Anything bothering you?'), findsOneWidget);
      },
    );
  });
}

HealthNote _note(String id, int daysAgo, List<Symptom> symptoms) => HealthNote(
  id: id,
  dateTime: screenshotMoment.subtract(Duration(days: daysAgo)),
  symptomsList: symptoms,
  createdAt: screenshotMoment.subtract(Duration(days: daysAgo)),
);

class _SpokenByTheTest() implements Dictation {
  late void Function(String words) say;
  late void Function() _onEnded;

  @override
  Future<void> listen({
    required void Function(String words) onWords,
    required void Function() onEnded,
  }) async {
    say = onWords;
    _onEnded = onEnded;
  }

  @override
  Future<void> stop() async => _onEnded();
}

class _UnreachableReader() implements OwnWordsReader {
  @override
  Future<List<Symptom>> read(
    String words, {
    required Iterable<String> knownNames,
  }) async => throw LlmUnreachableException();
}

class _NotesInMemory(var List<HealthNote> notes) extends HealthNotesNotifier {
  @override
  Future<List<HealthNote>> build() async => notes;

  @override
  Future<String> addNote({
    required dateTime,
    required symptomsList,
    required drugDoses,
    appliedTools = const [],
    required notes,
  }) async {
    final note = HealthNote(
      id: 'spoken',
      dateTime: dateTime,
      symptomsList: symptomsList,
      createdAt: dateTime,
    );
    this.notes = [note, ...this.notes];
    state = AsyncData(this.notes);
    return note.id;
  }

  @override
  Future<void> deleteNote(String id) async {
    notes = notes.where((note) => note.id != id).toList();
    state = AsyncData(notes);
  }

  HealthNote named(String id) => notes.singleWhere((note) => note.id == id);

  void log(HealthNote note) {
    notes = [note, ...notes];
    state = AsyncData(notes);
  }

  @override
  Future<void> updateNote({
    required id,
    required dateTime,
    required symptomsList,
    required drugDoses,
    appliedTools = const [],
    required notes,
  }) async {
    this.notes = [
      for (final note in this.notes)
        note.id == id
            ? note.copyWith(symptomsList: symptomsList, notes: notes)
            : note,
    ];
    state = AsyncData(this.notes);
  }

  void clear() {
    notes = [];
    state = const AsyncData([]);
  }
}

class _SoreAnkleCondition() extends ConditionsNotifier {
  @override
  Future<List<Condition>> build() async => [
    Condition(
      id: 'ankle-condition',
      userId: 'local',
      name: 'Left ankle',
      startDate: screenshotMoment,
      createdAt: screenshotMoment,
      updatedAt: screenshotMoment,
    ),
  ];
}
