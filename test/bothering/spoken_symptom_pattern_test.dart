import 'package:flutter_test/flutter_test.dart';
import 'package:health/bothering/spoken_symptom_pattern.dart';
import 'package:health/models/symptom.dart';

List<Symptom>? _symptomsIn(String words) =>
    SpokenSymptomPattern(words).completeSymptoms;

void main() {
  test('fills the three fields, however dictation punctuates them', () {
    for (final words in [
      'symptom ankle, sub symptom left, score 7',
      'Symptom ankle sub symptom left score seven.',
      'Symptom: Ankle. Sub-symptom: left. Score: 7.',
      'symptom ankle subsymptom left score 7 out of 10',
    ]) {
      final Symptom symptom = _symptomsIn(words)!.single;
      expect(symptom.majorComponent.toLowerCase(), 'ankle', reason: words);
      expect(symptom.minorComponent, 'left', reason: words);
      expect(symptom.severityLevel, 7, reason: words);
      expect(symptom.additionalNotes, isEmpty, reason: words);
    }
  });

  test('takes several complaints, with the sub symptom optional', () {
    final List<Symptom> symptoms = _symptomsIn(
      'symptom lower back score for since the run, symptom neck sub symptom '
      'right side score 10',
    )!;

    expect(symptoms.map((symptom) => symptom.fullDescription), [
      'lower back',
      'neck - right side',
    ]);
    expect(symptoms.map((symptom) => symptom.severityLevel), [4, 10]);
    expect(symptoms.first.additionalNotes, 'since the run');
  });

  test('leaves anything else to be read as ordinary words', () {
    for (final words in [
      '',
      'my ankle is sore, like a four',
      'the only symptom is a headache, score 3',
      'score 4',
      'symptom ankle sub symptom left',
      'symptom ankle score eleven',
      'symptom score 4',
      'symptom ankle score 4 symptom neck',
    ]) {
      expect(_symptomsIn(words), isNull, reason: words);
    }
  });

  test('names what has been heard while the rest is still coming', () {
    final HeardSymptom heard = SpokenSymptomPattern('symptom ankle sub symptom')
        .heard!
        .single;

    expect(heard.major, 'ankle');
    expect(heard.minor, isEmpty);
    expect(heard.score, isNull);
  });
}
