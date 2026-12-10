import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:malika_app/brain/image_generator.dart';
import 'package:malika_app/brain/llm_provider.dart';
import 'package:malika_app/settings/settings_store.dart';

import 'support/fakes.dart';
import 'support/memory_secret_store.dart';

void main() {
  late SettingsStore settings;

  setUp(() async {
    settings = SettingsStore(MemorySecretStore());
    await settings.setGeminiKey('g-key');
  });

  test("Gemini qaytargan base64 rasm baytlarga aylanadi", () async {
    late http.Request sent;
    final client = MockClient((req) async {
      sent = req;
      return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'Mana'},
                    {
                      'inlineData': {'mimeType': 'image/png', 'data': base64Encode([1, 2, 3])}
                    },
                  ]
                }
              }
            ]
          }),
          200);
    });
    final gen = ImageGenerator(client, settings, FakeConnectivity(online: true));

    final bytes = await gen.generate('tog\'lar manzarasi');

    expect(bytes, [1, 2, 3]);
    expect(sent.url.path, contains(geminiImageModel));
    expect(sent.headers['x-goog-api-key'], 'g-key');
    final body = jsonDecode(sent.body) as Map;
    expect(body['generationConfig']['responseModalities'], ['IMAGE']);
  });

  test("internet yo'q bo'lsa offline xatosi", () async {
    final gen = ImageGenerator(MockClient((_) async => http.Response('', 500)), settings,
        FakeConnectivity(online: false));
    expect(
      () => gen.generate('mushuk'),
      throwsA(isA<LlmException>().having((e) => e.code, 'code', 'offline')),
    );
  });

  test("kalit yo'q bo'lsa auth xatosi", () async {
    await settings.setGeminiKey(null);
    final gen = ImageGenerator(MockClient((_) async => http.Response('', 500)), settings,
        FakeConnectivity(online: true));
    expect(
      () => gen.generate('mushuk'),
      throwsA(isA<LlmException>().having((e) => e.code, 'code', 'auth')),
    );
  });

  test("rasm so'rovi aniqlanadi", () {
    expect(imagePromptOf('Rasm chiz: tog\'lar'), "tog'lar");
    expect(imagePromptOf('rasm chizib ber mushuk'), 'mushuk');
    expect(imagePromptOf('Salom'), isNull);
  });
}
