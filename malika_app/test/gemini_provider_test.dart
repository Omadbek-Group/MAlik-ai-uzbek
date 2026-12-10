import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:malika_app/brain/gemini_provider.dart';
import 'package:malika_app/brain/llm_provider.dart';
import 'package:malika_app/chat/chat_message.dart';
import 'package:malika_app/settings/settings_store.dart';

import 'support/memory_secret_store.dart';

String _chunk(String t) => 'data: ${jsonEncode({
      'candidates': [
        {
          'content': {
            'parts': [
              {'text': t},
            ],
          },
        },
      ],
    })}\n\n';

final _request = LlmRequest(
  history: [
    ChatMessage(id: '1', role: Role.user, text: 'Salom'),
    ChatMessage(id: '2', role: Role.ai, text: 'Salom, Ustoz'),
    ChatMessage(id: '3', role: Role.user, text: 'Qandaysan?'),
  ],
  system: 'Sen Malikasan',
);

void main() {
  late SettingsStore settings;

  setUp(() async {
    settings = SettingsStore(MemorySecretStore());
    await settings.setGeminiKey('g-key');
  });

  test("ikki SSE bo'lak ketma-ket chiqadi", () async {
    late http.Request sent;
    final client = MockClient((req) async {
      sent = req;
      return http.Response(_chunk('Yaxshi') + _chunk(', rahmat'), 200);
    });

    final out = await GeminiProvider(client, settings).generate(_request).toList();

    expect(out, ['Yaxshi', ', rahmat']);
    expect(sent.url.path, endsWith('/models/gemini-2.0-flash:streamGenerateContent'));
    expect(sent.url.queryParameters['alt'], 'sse');
    expect(sent.headers['x-goog-api-key'], 'g-key');
    final body = jsonDecode(sent.body) as Map<String, dynamic>;
    expect((body['contents'] as List).map((c) => c['role']), ['user', 'model', 'user']);
    expect(body['systemInstruction'], {
      'parts': [
        {'text': 'Sen Malikasan'},
      ],
    });
  });

  test('403 -> LlmException(auth)', () async {
    final client = MockClient((_) async => http.Response('{}', 403));

    expect(
      GeminiProvider(client, settings).generate(_request).toList(),
      throwsA(isA<LlmException>().having((e) => e.code, 'code', 'auth')),
    );
  });

  test("so'rovda Google qidiruvi yoqilgan", () async {
    late http.Request sent;
    final client = MockClient((req) async {
      sent = req;
      return http.Response(_chunk('ok'), 200);
    });
    await GeminiProvider(client, settings).generate(_request).toList();
    final body = jsonDecode(sent.body) as Map<String, dynamic>;
    expect(body['tools'], [
      {'google_search': <String, dynamic>{}},
    ]);
  });
}
