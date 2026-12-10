import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:malika_app/brain/claude_provider.dart';
import 'package:malika_app/brain/llm_provider.dart';
import 'package:malika_app/chat/chat_message.dart';
import 'package:malika_app/settings/settings_store.dart';

import 'support/memory_secret_store.dart';

String _sse(List<Map<String, dynamic>> events) => events
    .map((e) => 'event: ${e['type']}\ndata: ${jsonEncode(e)}\n\n')
    .join();

Map<String, dynamic> _text(String t) => {
      'type': 'content_block_delta',
      'index': 0,
      'delta': {'type': 'text_delta', 'text': t},
    };

final _request = LlmRequest(
  history: [ChatMessage(id: '1', role: Role.user, text: 'Salom')],
  system: 'Sen Malikasan',
);

void main() {
  late SettingsStore settings;

  setUp(() async {
    settings = SettingsStore(MemorySecretStore());
    await settings.setClaudeKey('test-key');
  });

  test("so'rov to'g'ri tuziladi va matn bo'laklari chiqadi", () async {
    late http.Request sent;
    final client = MockClient((req) async {
      sent = req;
      return http.Response(
        _sse([
          {'type': 'message_start'},
          _text('Sal'),
          _text('om'),
          {'type': 'message_delta', 'delta': {'stop_reason': 'end_turn'}},
          {'type': 'message_stop'},
        ]),
        200,
      );
    });

    final out = await ClaudeProvider(client, settings).generate(_request).toList();

    expect(out, ['Sal', 'om']);
    expect(sent.url.toString(), 'https://api.anthropic.com/v1/messages');
    expect(sent.headers['x-api-key'], 'test-key');
    expect(sent.headers['anthropic-version'], '2026-10-21');
    expect(sent.headers['anthropic-beta'], 'server-side-fallback-2026-07-01');
    final body = jsonDecode(sent.body) as Map<String, dynamic>;
    expect(body['model'], 'claude-opus-5-5');
    expect(body['stream'], isTrue);
    expect(body['fallbacks'], 'default');
    expect(body['max_tokens'], 64000);
    expect(body['output_config'], {'effort': 'low'});
    expect(body['system'], 'Sen Malikasan');
    expect(body['messages'], [
      {'role': 'user', 'content': 'Salom'},
    ]);
  });

  test('refusal -> RefusalException', () async {
    final client = MockClient((_) async => http.Response(
          _sse([
            _text('Kech'),
            {
              'type': 'message_delta',
              'delta': {'stop_reason': 'refusal'},
            },
          ]),
          200,
        ));

    expect(
      ClaudeProvider(client, settings).generate(_request).toList(),
      throwsA(isA<RefusalException>()),
    );
  });

  test("401 -> LlmException(auth)", () async {
    final client = MockClient((_) async => http.Response('{"error":{}}', 401));

    expect(
      ClaudeProvider(client, settings).generate(_request).toList(),
      throwsA(isA<LlmException>().having((e) => e.code, 'code', 'auth')),
    );
  });

  test("kalit yo'q -> isReady false", () async {
    await settings.setClaudeKey(null);
    final p = ClaudeProvider(MockClient((_) async => http.Response('', 200)), settings);

    expect(await p.isReady(), isFalse);
    expect(p.id, 'claude');
  });

  test("so'rovda veb qidiruv vositasi bor", () {
    final body = ClaudeProvider.buildBody(_request);
    final tools = body['tools'] as List;
    expect((tools.first as Map)['type'], 'web_search_20260209');
    expect((tools.first as Map)['name'], 'web_search');
  });
}
