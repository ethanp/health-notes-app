import 'package:health/models/symptom.dart';

/// One complaint as far as the spoken pattern has named it.
class HeardSymptom() {
  String major = '';
  String minor = '';

  /// Null until a number from 1 to 10 follows "score".
  int? score;

  /// What was said after the number.
  String notes = '';
}

/// Words read by the spoken pattern "symptom ..., sub symptom ..., score ...",
/// repeated once per complaint, with "sub symptom" optional.
class SpokenSymptomPattern(final String words) {
  static final _keyword = RegExp(
    r'\b(sub[\s-]*symptom|symptom|score)\b',
    caseSensitive: false,
  );
  static final _edgePunctuation = RegExp(r'^[\s,.;:!?-]+|[\s,.;:!?-]+$');
  static final _scoreAndRest = RegExp(
    r'^(\d+|[a-z]+)(.*)$',
    caseSensitive: false,
  );
  static final _outOfTen = RegExp(
    r'^(out of|/)\s*(10|ten)\b',
    caseSensitive: false,
  );

  /// Number words, and what dictation writes when it mishears one.
  static const _spokenScores = {
    'one': 1,
    'won': 1,
    'two': 2,
    'to': 2,
    'too': 2,
    'three': 3,
    'four': 4,
    'for': 4,
    'five': 5,
    'six': 6,
    'seven': 7,
    'eight': 8,
    'ate': 8,
    'nine': 9,
    'ten': 10,
  };

  /// The complaints named so far, in spoken order. Null when the words do not
  /// follow the pattern, such as ordinary speech.
  late final List<HeardSymptom>? heard = _read();

  /// The symptoms to record, or null unless every complaint has both a name
  /// and a score.
  List<Symptom>? get completeSymptoms {
    final List<HeardSymptom>? complaints = heard;
    if (complaints == null ||
        complaints.any(
          (complaint) => complaint.major.isEmpty || complaint.score == null,
        )) {
      return null;
    }
    return [
      for (final complaint in complaints)
        Symptom(
          majorComponent: complaint.major,
          minorComponent: complaint.minor,
          severityLevel: complaint.score!,
          additionalNotes: complaint.notes,
        ),
    ];
  }

  List<HeardSymptom>? _read() {
    final List<RegExpMatch> keywords = _keyword.allMatches(words).toList();
    if (keywords.isEmpty || _trimmed(0, keywords.first.start).isNotEmpty) {
      return null;
    }
    final complaints = <HeardSymptom>[];
    for (var position = 0; position < keywords.length; position++) {
      final String keyword = keywords[position][0]!.toLowerCase();
      final String spoken = _trimmed(
        keywords[position].end,
        position + 1 < keywords.length
            ? keywords[position + 1].start
            : words.length,
      );
      if (keyword == 'symptom') {
        complaints.add(HeardSymptom()..major = spoken);
        continue;
      }
      if (complaints.isEmpty) return null;
      if (keyword != 'score') {
        complaints.last.minor = spoken;
        continue;
      }
      _readScore(spoken, into: complaints.last);
    }
    return complaints;
  }

  void _readScore(String spoken, {required HeardSymptom into}) {
    final RegExpMatch? parts = _scoreAndRest.firstMatch(spoken);
    if (parts == null) return;
    final int? score =
        int.tryParse(parts[1]!) ?? _spokenScores[parts[1]!.toLowerCase()];
    if (score == null || score < 1 || score > 10) return;
    into.score = score;
    into.notes = parts[2]!
        .trim()
        .replaceFirst(_outOfTen, '')
        .replaceAll(_edgePunctuation, '');
  }

  String _trimmed(int start, int end) =>
      words.substring(start, end).replaceAll(_edgePunctuation, '');
}
