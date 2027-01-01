import 'package:ethan_utils/ethan_utils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_to_text.dart';

const _logger = ELogger('Dictation');

/// Speech turned into text while the person talks.
abstract interface class Dictation() {
  /// [onWords] gets everything heard so far. [onEnded] is called once, when
  /// [stop] is called or the person pauses. Throws when the phone will not
  /// listen, such as when permission is off.
  Future<void> listen({
    required void Function(String words) onWords,
    required void Function() onEnded,
  });

  Future<void> stop();
}

class PhoneDictation() implements Dictation {
  static const _pauseThatEnds = Duration(seconds: 3);

  final SpeechToText _speechToText = SpeechToText();
  void Function()? _onEnded;

  @override
  Future<void> listen({
    required void Function(String words) onWords,
    required void Function() onEnded,
  }) async {
    final bool isAvailable = await _speechToText.initialize(
      onStatus: (status) {
        if (status == SpeechToText.doneStatus) _end();
      },
      onError: _endAfterError,
    );
    if (!isAvailable) {
      throw StateError(
        'Turn on Microphone and Speech Recognition for Health in Settings.',
      );
    }
    _onEnded = onEnded;
    await _speechToText.listen(
      onResult: (recognition) => onWords(recognition.recognizedWords),
      listenOptions: SpeechListenOptions(
        listenMode: ListenMode.dictation,
        pauseFor: _pauseThatEnds,
      ),
    );
  }

  @override
  Future<void> stop() => _speechToText.stop();

  /// Silence and unrecognized speech arrive here too, so what was heard
  /// before is kept rather than reported as a failure.
  void _endAfterError(SpeechRecognitionError error) {
    _logger.warn('Speech recognition: ${error.errorMsg}');
    _end();
  }

  void _end() {
    final void Function()? onEnded = _onEnded;
    _onEnded = null;
    onEnded?.call();
  }
}

final dictationProvider = Provider<Dictation>((ref) => PhoneDictation());
