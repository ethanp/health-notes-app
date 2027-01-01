import 'dart:async';

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:ethan_sync/ethan_sync.dart';
import 'package:ethan_ui/ethan_ui.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health/bothering/dictation.dart';
import 'package:health/bothering/own_words_reader.dart';
import 'package:health/bothering/spoken_symptom_pattern.dart';
import 'package:health/models/condition.dart';
import 'package:health/models/health_note.dart';
import 'package:health/models/symptom.dart';
import 'package:health/providers/conditions_provider.dart';
import 'package:health/providers/health_notes_provider.dart';

enum BotheringPhase() {
  /// Waiting for the mic.
  asking,
  listening,

  /// Turning the words into a saved note.
  recording,

  /// The words are kept because nothing could be recorded from them.
  unrecorded,
}

/// Where the answer to "Anything bothering you?" stands.
class const BotheringAnswer({
  final BotheringPhase phase = BotheringPhase.asking,
  final String words = '',

  /// The note just recorded into, which can still be undone.
  final String? savedNoteId,

  /// The note as it was when these words joined it; null when they started a
  /// note of their own.
  final HealthNote? joinedNote,

  /// What the words added to [savedNoteId].
  final List<Symptom> addedSymptoms = const [],

  /// In [BotheringPhase.unrecorded], why, and what the person can do.
  final String notSavedReason = '',
});

/// Takes the spoken answer to "Anything bothering you?" and records it as a
/// note, or into one logged in the past 5 minutes. It outlives the card, which is rebuilt as the notes list changes.
class BotheringNotifier() extends Notifier<BotheringAnswer> {
  static const _undoOffered = Duration(minutes: 2);
  static const _joinsNoteLoggedWithin = Duration(minutes: 5);

  Timer? _undoExpiry;

  @override
  BotheringAnswer build() {
    ref.onDispose(() => _undoExpiry?.cancel());
    return const BotheringAnswer();
  }

  Future<void> startListening() async {
    if (state.phase == BotheringPhase.listening ||
        state.phase == BotheringPhase.recording) {
      return;
    }
    _undoExpiry?.cancel();
    state = const BotheringAnswer(phase: BotheringPhase.listening);
    try {
      await ref
          .read(dictationProvider)
          .listen(
            onWords: (words) {
              if (state.phase != BotheringPhase.listening) return;
              state = BotheringAnswer(
                phase: BotheringPhase.listening,
                words: words,
              );
            },
            onEnded: _recordHeardWords,
          );
    } catch (error, stackTrace) {
      errorBus.add(AppError('Listen', error, stackTrace));
      state = const BotheringAnswer();
    }
  }

  Future<void> stopListening() => ref.read(dictationProvider).stop();

  /// Records the words already heard, after a failure.
  Future<void> retry() => _record(state.words);

  void discardWords() => state = const BotheringAnswer();

  /// Takes back what the last words added, leaving the rest of a note they
  /// joined, edits made since included.
  Future<void> undo() async {
    final BotheringAnswer undone = state;
    final String? noteId = undone.savedNoteId;
    if (noteId == null) return;
    _undoExpiry?.cancel();
    state = const BotheringAnswer();
    final HealthNotesNotifier notesNotifier = ref.read(
      healthNotesProvider.notifier,
    );
    if (undone.joinedNote == null) {
      await notesNotifier.deleteNote(noteId);
      return;
    }
    final HealthNote? note = (await ref.read(healthNotesProvider.future))
        .where((note) => note.id == noteId)
        .firstOrNull;
    if (note == null) return;
    final List<Symptom> remaining = [...note.symptomsList];
    for (final symptom in undone.addedSymptoms) {
      final int position = remaining.lastIndexOf(symptom);
      if (position >= 0) remaining.removeAt(position);
    }
    await _saveSymptoms(note, remaining);
  }

  Future<void> _saveSymptoms(HealthNote note, List<Symptom> symptoms) => ref
      .read(healthNotesProvider.notifier)
      .updateNote(
        id: note.id,
        dateTime: note.dateTime,
        symptomsList: symptoms,
        drugDoses: note.drugDoses,
        appliedTools: note.appliedTools,
        notes: note.notes,
      );

  /// The latest note logged in the past 5 minutes, which new words join.
  HealthNote? _noteToJoin(List<HealthNote> notes) {
    final DateTime now = clock.now();
    return notes
        .where(
          (note) =>
              !note.dateTime.isAfter(now) &&
              now.difference(note.dateTime) <= _joinsNoteLoggedWithin,
        )
        .sortedBy((note) => note.dateTime)
        .lastOrNull;
  }

  void _recordHeardWords() {
    if (state.phase != BotheringPhase.listening) return;
    if (state.words.trim().isEmpty) {
      state = const BotheringAnswer();
      return;
    }
    _record(state.words);
  }

  /// The spoken pattern is matched here; only other words go to the AI.
  Future<void> _record(String words) async {
    state = BotheringAnswer(phase: BotheringPhase.recording, words: words);
    try {
      final List<HealthNote> pastNotes = await ref.read(
        healthNotesProvider.future,
      );
      final Map<String, String> spellings = {
        for (final note in pastNotes.reversed)
          for (final symptom in note.validSymptoms)
            for (final name in [symptom.majorComponent, symptom.minorComponent])
              name.toLowerCase(): name,
      };
      final List<Symptom> symptoms =
          SpokenSymptomPattern(words).completeSymptoms ??
          await ref
              .read(ownWordsReaderProvider)
              .read(
                words,
                knownNames: {
                  for (final note in pastNotes)
                    for (final symptom in note.validSymptoms)
                      symptom.majorComponent,
                },
              );
      if (symptoms.isEmpty) {
        _keepUnrecorded(words, 'no symptom was found in that.');
        return;
      }
      final List<Condition> conditions = await ref.read(
        conditionsProvider.future,
      );
      final List<Symptom> filed = [
        for (final symptom in symptoms)
          _filedAsBefore(symptom, spellings: spellings, conditions: conditions),
      ];
      final HealthNote? joinedNote = _noteToJoin(
        await ref.read(healthNotesProvider.future),
      );
      final String noteId;
      if (joinedNote == null) {
        noteId = await ref
            .read(healthNotesProvider.notifier)
            .addNote(
              dateTime: clock.now(),
              symptomsList: filed,
              drugDoses: const [],
              notes: '',
            );
      } else {
        noteId = joinedNote.id;
        await _saveSymptoms(joinedNote, [...joinedNote.symptomsList, ...filed]);
      }
      state = BotheringAnswer(
        savedNoteId: noteId,
        joinedNote: joinedNote,
        addedSymptoms: filed,
      );
      _undoExpiry = Timer(_undoOffered, () => state = const BotheringAnswer());
    } on LlmUnreachableException {
      // Expected away from home, so explained on the card and not reported.
      _keepUnrecorded(
        words,
        'your home server did not answer. Join home Wi-Fi or Tailscale and '
        'try again. "Symptom, sub symptom, score" works offline.',
      );
    } catch (error, stackTrace) {
      errorBus.add(AppError('Record what is bothering you', error, stackTrace));
      _keepUnrecorded(
        words,
        error is LlmException ? error.message : 'something went wrong.',
      );
    }
  }

  void _keepUnrecorded(String words, String reason) => state = BotheringAnswer(
    phase: BotheringPhase.unrecorded,
    words: words,
    notSavedReason: reason,
  );

  /// Spells the names as earlier notes did, so trends count them together, and
  /// links an active condition of the same name.
  Symptom _filedAsBefore(
    Symptom symptom, {
    required Map<String, String> spellings,
    required List<Condition> conditions,
  }) {
    String spelled(String name) =>
        spellings[name.toLowerCase()] ?? name.capitalize;
    final Symptom respelled = symptom.copyWith(
      majorComponent: spelled(symptom.majorComponent),
      minorComponent: spelled(symptom.minorComponent),
    );
    final Set<String> conditionNames = {
      respelled.majorComponent.toLowerCase(),
      '${respelled.minorComponent} ${respelled.majorComponent}'
          .trim()
          .toLowerCase(),
    };
    return respelled.copyWith(
      conditionId: conditions
          .where(
            (condition) =>
                condition.isActive &&
                conditionNames.contains(condition.name.toLowerCase()),
          )
          .firstOrNull
          ?.id,
    );
  }
}

final botheringProvider = NotifierProvider<BotheringNotifier, BotheringAnswer>(
  BotheringNotifier.new,
);
