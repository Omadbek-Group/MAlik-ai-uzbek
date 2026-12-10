import 'dart:convert';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:http/http.dart' as http;

import '../brain/connectivity.dart';
import '../brain/http_errors.dart';
import '../brain/llm_provider.dart';
import '../settings/settings_store.dart';
import 'speech_output.dart';

/// Gemini TTS: o'zbek tilini (Northern Uzbek) tabiiy o'qiydi, tilni o'zi aniqlaydi.
const geminiTtsModel = 'gemini-3.8-flash-tts';

/// Kompyuterdagi Malika bilan bir xil ovoz.
const malikaVoice = 'Leda';

const _style = "o'zbek tilida, tabiiy, iliq va xotirjam ayol ovozida, "
    "o'zbekcha talaffuz bilan";

/// WAV baytlarini ijro etadi.
abstract class AudioSink {
  Future<void> playWav(Uint8List wav);
  Future<void> stop();
}

class AudioPlayersSink implements AudioSink {
  final _player = AudioPlayer();

  @override
  Future<void> playWav(Uint8List wav) async {
    await _player.stop();
    await _player.play(BytesSource(wav, mimeType: 'audio/wav'));
    await _player.onPlayerComplete.first;
  }

  @override
  Future<void> stop() => _player.stop();
}

/// Internet bo'lganda: Gemini'ning o'zbekcha ovozi.
class GeminiVoiceOutput implements SpeechOutput {
  GeminiVoiceOutput(this._client, this._settings, this._net, this._sink);

  final http.Client _client;
  final SettingsStore _settings;
  final Connectivity _net;
  final AudioSink _sink;

  @override
  Future<bool> isReady() async => await _settings.geminiKey() != null && await _net.isOnline();

  @override
  Future<void> speak(String text) async {
    final key = await _settings.geminiKey();
    if (key == null) throw LlmException('auth', 'Gemini kaliti kiritilmagan');
    final req = http.Request(
        'POST', Uri.parse('https://generativelanguage.googleapis.com/v1beta/interactions'))
      ..headers.addAll({'content-type': 'application/json', 'x-goog-api-key': key})
      ..body = jsonEncode({
        'model': geminiTtsModel,
        'input': [
          {
            'type': 'user_input',
            'content': [
              {
                'type': 'text',
                'text': text,
                'annotations': [
                  {'type': 'speech_metadata', 'style': _style},
                ],
              },
            ],
          },
        ],
        'response_format': {'type': 'audio', 'mime_type': 'audio/wav'},
        'generation_config': {
          'speech_config': [
            {'voice': malikaVoice},
          ],
        },
      });
    final res = await sendOrNetworkError(_client, req);
    if (res.statusCode != 200) throw await errorFromResponse(res);
    final wav = _audioOf(jsonDecode(await res.stream.bytesToString()));
    if (wav == null) throw LlmException('server', 'Ovoz qaytmadi');
    await _sink.playWav(wav);
  }

  static Uint8List? _audioOf(Object? json) {
    final steps = json is Map ? json['steps'] : null;
    if (steps is! List) return null;
    for (final s in steps.reversed) {
      if (s is! Map || s['type'] != 'model_output') continue;
      final content = s['content'];
      if (content is! List) continue;
      for (final c in content.reversed) {
        if (c is Map && c['type'] == 'audio' && c['data'] is String) {
          return base64Decode(c['data'] as String);
        }
      }
    }
    return null;
  }

  @override
  Future<void> stop() => _sink.stop();
}

/// Eng yaxshi mavjud ovoz: internetda Gemini, aks holda telefon ovozi.
class BestVoiceOutput implements SpeechOutput {
  BestVoiceOutput(this._online, this._system);

  final SpeechOutput _online;
  final SpeechOutput _system;

  @override
  Future<bool> isReady() async => await _online.isReady() || await _system.isReady();

  @override
  Future<void> speak(String text) async {
    if (await _online.isReady()) {
      try {
        await _online.speak(text);
        return;
      } catch (_) {
        // Internet uzilsa yoki limit tugasa — telefon ovozi bilan davom etamiz.
      }
    }
    await _system.speak(text);
  }

  @override
  Future<void> stop() async {
    await _online.stop();
    await _system.stop();
  }
}
