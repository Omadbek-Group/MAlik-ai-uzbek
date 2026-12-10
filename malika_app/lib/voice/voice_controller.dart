import 'dart:async';

import 'speech_input.dart';
import 'speech_output.dart';
import 'text_cleaner.dart';

export 'speech_input.dart' show Transcript, pcm16ToFloat32;

sealed class VoiceEvent {
  const VoiceEvent();
}

class VoiceUnavailable extends VoiceEvent {
  const VoiceUnavailable(this.what);

  /// `input` (eshitish) yoki `output` (gapirish).
  final String what;
}

class Listening extends VoiceEvent {
  const Listening(this.partial);
  final String partial;
}

/// Eshitish va gapirishni birlashtiradi. Ustoz gapira boshlasa, Malika jim bo'ladi.
class VoiceController {
  VoiceController(this._input, this._output);

  final SpeechInput _input;
  final SpeechOutput _output;
  final _events = StreamController<VoiceEvent>.broadcast();
  final _finals = StreamController<String>.broadcast();
  StreamSubscription<Transcript>? _sub;

  Stream<VoiceEvent> get events => _events.stream;
  Stream<String> get finalTranscripts => _finals.stream;
  bool get listening => _sub != null;

  Future<void> say(String aiText) async {
    final text = cleanForTts(aiText);
    if (text.isEmpty) return;
    if (!await _output.isReady()) {
      _events.add(const VoiceUnavailable('output'));
      return;
    }
    await _output.speak(text);
  }

  Future<void> startListening() async {
    await _output.stop();
    if (!await _input.isReady()) {
      _events.add(const VoiceUnavailable('input'));
      return;
    }
    await _sub?.cancel();
    _sub = _input.listen().listen((t) {
      if (!t.isFinal) {
        _events.add(Listening(t.text));
      } else if (t.text.trim().isNotEmpty) {
        _finals.add(t.text.trim());
      }
    }, onDone: () => _sub = null);
  }

  Future<void> stopListening() async {
    await _sub?.cancel();
    _sub = null;
    await _input.stop();
  }
}
