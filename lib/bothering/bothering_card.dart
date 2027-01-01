import 'package:ethan_ui/ethan_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health/bothering/bothering_answer.dart';
import 'package:health/bothering/spoken_symptom_pattern.dart';
import 'package:health/models/health_note.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// "Anything bothering you?" on top of Notes: the mic, and the spoken pattern
/// whose three parts fill in as they are heard.
class const BotheringCard() extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final BotheringAnswer answer = ref.watch(botheringProvider);
    final BotheringNotifier botheringNotifier = ref.read(
      botheringProvider.notifier,
    );
    return Container(
      margin: const EdgeInsets.only(bottom: ELayout.spaceXs),
      padding: const EdgeInsets.all(ELayout.spaceLg),
      decoration: BoxDecoration(
        color: EColors.backgroundLift,
        borderRadius: ELayout.borderRadiusLg,
        border: Border.all(color: EColors.accent.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Anything bothering you?',
                  style: EText.sectionTitle,
                ),
              ),
              _micButton(answer.phase, botheringNotifier),
            ],
          ),
          ELayout.vSpace.md,
          _spokenPattern(answer),
          if (answer.phase != BotheringPhase.asking && answer.words.isNotEmpty)
            ..._heardWords(answer, botheringNotifier),
        ],
      ),
    );
  }

  Widget _micButton(BotheringPhase phase, BotheringNotifier botheringNotifier) {
    if (phase == BotheringPhase.recording) {
      return const SizedBox.square(
        dimension: 40,
        child: Padding(
          padding: EdgeInsets.all(ELayout.spaceSm),
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    final bool isListening = phase == BotheringPhase.listening;
    return IconButton.filled(
      tooltip: isListening ? 'Stop listening' : 'Say what is bothering you',
      style: IconButton.styleFrom(
        backgroundColor: EColors.accent,
        foregroundColor: Colors.white,
        side: isListening
            ? BorderSide(
                color: EColors.accentGlow.withValues(alpha: 0.5),
                width: 5,
              )
            : null,
      ),
      onPressed: isListening
          ? botheringNotifier.stopListening
          : botheringNotifier.startListening,
      icon: Icon(isListening ? Icons.stop : Icons.mic),
    );
  }

  /// Examples until the words follow the pattern, then what has been heard of
  /// the last complaint.
  Widget _spokenPattern(BotheringAnswer answer) {
    final HeardSymptom? heard = SpokenSymptomPattern(answer.words)
        .heard
        ?.lastOrNull;
    String filled(String? heardPart, {required String example}) {
      if (heard == null) return example;
      if (heardPart == null || heardPart.isEmpty) return '...';
      return heardPart;
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _patternPart(
            spoken: 'Symptom',
            filled: filled(heard?.major, example: 'Ankle'),
            color: EColors.accentGlow,
            flex: 3,
          ),
          ELayout.hSpace.sm,
          _patternPart(
            spoken: 'Sub symptom',
            filled: filled(heard?.minor, example: 'Left'),
            color: EColors.pending,
            flex: 4,
          ),
          ELayout.hSpace.sm,
          _patternPart(
            spoken: 'Score',
            filled: filled(heard?.score?.toString(), example: '4'),
            color: EColors.shipping,
            flex: 2,
          ),
        ],
      ),
    );
  }

  Widget _patternPart({
    required String spoken,
    required String filled,
    required Color color,
    required int flex,
  }) => Expanded(
    flex: flex,
    child: Container(
      padding: const EdgeInsets.symmetric(
        horizontal: ELayout.spaceSm,
        vertical: ELayout.spaceXs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: ELayout.borderRadiusMd,
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('“$spoken”', style: EText.label.small.copyWith(color: color)),
          Text(filled, style: EText.body.small),
        ],
      ),
    ),
  );

  List<Widget> _heardWords(
    BotheringAnswer answer,
    BotheringNotifier botheringNotifier,
  ) => [
    ELayout.vSpace.sm,
    Text(answer.words, style: EText.body.small.muted),
    if (answer.phase == BotheringPhase.unrecorded) ...[
      ELayout.vSpace.sm,
      Text('Not saved: ${answer.notSavedReason}', style: EText.body.small),
      Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: botheringNotifier.discardWords,
            child: const Text('Discard'),
          ),
          TextButton(
            onPressed: botheringNotifier.retry,
            child: const Text('Try again'),
          ),
        ],
      ),
    ],
  ];
}

/// Sits over the note the card just recorded.
class const BotheringSavedBanner() extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final HealthNote? joinedNote = ref.watch(
      botheringProvider.select((answer) => answer.joinedNote),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: ELayout.spaceLg),
      child: Row(
        children: [
          const Icon(Icons.check_circle, size: 16, color: EColors.success),
          ELayout.hSpace.sm,
          Expanded(
            child: Text(
              joinedNote == null
                  ? 'Saved just now'
                  : 'Added to the ${DateFormat.jm().format(joinedNote.dateTime)} '
                        'note',
              style: EText.body.small.muted,
            ),
          ),
          TextButton(
            onPressed: ref.read(botheringProvider.notifier).undo,
            child: const Text('Undo'),
          ),
        ],
      ),
    );
  }
}
