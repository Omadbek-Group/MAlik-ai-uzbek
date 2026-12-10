import 'package:flutter_tts/flutter_tts.dart';

abstract class SpeechOutput {
  Future<bool> isReady();
  Future<void> speak(String text);
  Future<void> stop();
}

/// Telefonning tizim ovozi: o'zbekcha bo'lsa o'sha, bo'lmasa turkcha.
class SystemTtsOutput implements SpeechOutput {
  SystemTtsOutput([FlutterTts? tts]) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;
  String? _lang;

  static const _preferred = ['uz-UZ', 'uz', 'tr-TR'];

  Future<String?> _pickLanguage() async {
    if (_lang != null) return _lang;
    for (final l in _preferred) {
      if (await _tts.isLanguageAvailable(l) == true) {
        await _tts.setLanguage(l);
        await _tts.awaitSpeakCompletion(true);
        return _lang = l;
      }
    }
    return null;
  }

  @override
  Future<bool> isReady() async => await _pickLanguage() != null;

  @override
  Future<void> speak(String text) async {
    if (await _pickLanguage() == null) return;
    await _tts.speak(text);
  }

  @override
  Future<void> stop() async => _tts.stop();
}
