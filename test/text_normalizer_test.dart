import 'package:flutter_test/flutter_test.dart';
import 'package:health/services/text_normalizer.dart';

void main() {
  group('SymptomNormalizer', () {
    test('should generate consistent keys', () {
      final key1 = SymptomNormalizer.pipeJoinedNormalizedPair(
        'Headache',
        'Severe',
      );
      final key2 = SymptomNormalizer.pipeJoinedNormalizedPair(
        'HEADACHE',
        'severe',
      );
      final key3 = SymptomNormalizer.pipeJoinedNormalizedPair(
        '  headache  ',
        '  SEVERE  ',
      );

      expect(key1, equals(key2));
      expect(key2, equals(key3));
      expect(key1, equals('headache|severe'));
    });

    test('should correctly compare symptoms', () {
      expect(
        SymptomNormalizer.areEqual('Headache', 'Severe', 'headache', 'severe'),
        isTrue,
      );
      expect(
        SymptomNormalizer.areEqual(
          '  Headache  ',
          'Severe',
          'HEADACHE',
          'SEVERE',
        ),
        isTrue,
      );
      expect(
        SymptomNormalizer.areEqual('Headache', 'Severe', 'Migraine', 'Mild'),
        isFalse,
      );
    });
  });

  group('CaseInsensitiveAggregator', () {
    test('should aggregate strings case-insensitively', () {
      final symptomNames = [
        'Headache',
        'headache',
        'HEADACHE',
        'Migraine',
        'migraine',
      ];
      final countByDisplay =
          CaseInsensitiveAggregator.countByCaseInsensitiveDisplay(symptomNames);

      expect(countByDisplay.length, equals(2));
      expect(countByDisplay['Headache'], equals(3));
      expect(countByDisplay['Migraine'], equals(2));
    });

    test('should preserve original casing in display names', () {
      final symptomNames = ['headache', 'Headache', 'HEADACHE'];
      final countByDisplay =
          CaseInsensitiveAggregator.countByCaseInsensitiveDisplay(symptomNames);

      expect(countByDisplay.containsKey('headache'), isTrue);
      expect(countByDisplay['headache'], equals(3));
    });

    test('should group items by string key case-insensitively', () {
      final symptomEntries = [
        {'name': 'Headache', 'severity': 5},
        {'name': 'headache', 'severity': 3},
        {'name': 'Migraine', 'severity': 8},
      ];

      final entriesByKey = CaseInsensitiveAggregator.groupByCaseInsensitiveKey(
        symptomEntries,
        (item) => item['name'] as String,
      );

      expect(entriesByKey.length, equals(2));
      expect(entriesByKey['Headache']?.length, equals(2));
      expect(entriesByKey['Migraine']?.length, equals(1));
    });
  });
}
