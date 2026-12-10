import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:malika_app/settings/settings_store.dart';
import 'package:malika_app/voice/gemini_voice.dart';
import 'package:malika_app/voice/speech_output.dart';

import 'support/fakes.dart';
import 'support/memory_secret_store.dart';

class FakeSink implements AudioSink {
  final played = <Uint8List>[];
  int stops = 0;
  @override
  Future<void> playWav(Uint8List wav) async => played.add(wav);
  @override
  Future<void> stop() async => stops++;
}

class FakeOut implements SpeechOutput {
  bool ready = true;
  final spoken = <String>[];
  int stops = 0;
  @override
  Future<bool> isReady() async => ready;
  @override
  Future<void> speak(String text) async => spoken.add(text);
  @override
  Future<void> stop() async => stops++;
}

String _reply(List<int> wav) => jsonEncode({
      'steps': [
        {'type': 'user_input', 'content': []},
        {
          'type': 'model_output',
          'content': [
            {'type': 'audio', 'mime_type': 'audio/wav', 'data': base64Encode(wav)},
          ],
        },
      ],
    });

void main() {
  late SettingsStore settings;
  late FakeSink sink;

  setUp(() async {
    settings = SettingsStore(MemorySecretStore());
    await settings.setGeminiKey('g-key');
    sink = FakeSink();
  });

  test("Gemini TTS so'rovi o'zbekcha ayol ovozi bilan yuboriladi va WAV ijro etiladi", () async {
    late http.Request sent;
    final client = MockClient((req) async {
      sent = req;
      return http.Response(_reply([82, 73, 70, 70]), 200);
    });
    final voice = GeminiVoiceOutput(client, settings, FakeConnectivity(online: true), sink);

    await voice.speak("Assalomu alaykum, Ustoz.");

    expect(sent.url.toString(), 'https://generativelanguage.googleapis.com/v1beta/interactions');
    expect(sent.headers['x-goog-api-key'], 'g-key');
    final body = jsonDecode(sent.body) as Map<String, dynamic>;
    expect(body['model'], geminiTtsModel);
    expect(body['response_format'], {'type': 'audio', 'mime_type': 'audio/wav'});
    expect(body['generation_config']['speech_config'], [
      {'voice': 'Leda'},
    ]);
    final content = (body['input'] as List).single['content'].single as Map;
    expect(content['text'], "Assalomu alaykum, Ustoz.");
    expect(content['annotations'].single['style'], contains("o'zbek"));
    expect(sink.played.single, [82, 73, 70, 70]);
  });

  test("internet yoki kalit bo'lmasa tayyor emas", () async {
    final client = MockClient((_) async => http.Response('', 500));
    expect(await GeminiVoiceOutput(client, settings, FakeConnectivity(online: false), sink).isReady(),
        isFalse);
    await settings.setGeminiKey(null);
    expect(await GeminiVoiceOutput(client, settings, FakeConnectivity(online: true), sink).isReady(),
        isFalse);
  });

  test("server xato bersa istisno chiqadi", () async {
    final client = MockClient((_) async => http.Response('{"error":{}}', 429));
    final voice = GeminiVoiceOutput(client, settings, FakeConnectivity(online: true), sink);
    expect(() => voice.speak('Salom'), throwsA(anything));
    expect(sink.played, isEmpty);
  });

  group('BestVoiceOutput', () {
    test("onlayn ovoz tayyor bo'lsa o'sha ishlatiladi", () async {
      final online = FakeOut();
      final system = FakeOut();
      await BestVoiceOutput(online, system).speak('Salom');
      expect(online.spoken, ['Salom']);
      expect(system.spoken, isEmpty);
    });

    test("onlayn ovoz tayyor bo'lmasa telefon ovozi", () async {
      final online = FakeOut()..ready = false;
      final system = FakeOut();
      await BestVoiceOutput(online, system).speak('Salom');
      expect(system.spoken, ['Salom']);
    });

    test("onlayn ovoz xato bersa telefon ovozi bilan aytiladi", () async {
      final system = FakeOut();
      await BestVoiceOutput(_Throwing(), system).speak('Salom');
      expect(system.spoken, ['Salom']);
    });

    test("stop ikkalasini ham to'xtatadi", () async {
      final online = FakeOut();
      final system = FakeOut();
      await BestVoiceOutput(online, system).stop();
      expect([online.stops, system.stops], [1, 1]);
    });
  });
}

class _Throwing extends FakeOut {
  @override
  Future<void> speak(String text) async => throw Exception('429');
}
