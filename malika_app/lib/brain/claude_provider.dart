import 'dart:convert';

import 'package:http/http.dart' as http;

import '../chat/chat_message.dart';
import '../settings/settings_store.dart';
import 'http_errors.dart';
import 'llm_provider.dart';
import 'sse.dart';

/// Anthropic Claude Messages API (oqimli).
class ClaudeProvider implements LlmProvider {
  ClaudeProvider(this._client, this._settings);

  final http.Client _client;
  final SettingsStore _settings;

  static final endpoint = Uri.parse('https://api.anthropic.com/v1/messages');
  static const model = 'claude-opus-5-5';

  @override
  String get id => 'claude';

  @override
  Future<bool> isReady() async => await _settings.claudeKey() != null;

  @override
  Stream<String> generate(LlmRequest r) async* {
    final key = await _settings.claudeKey();
    if (key == null) throw LlmException('auth', 'Claude kaliti kiritilmagan');

    final req = http.Request('POST', endpoint)
      ..headers.addAll({
        'content-type': 'application/json',
        'x-api-key': key,
        'anthropic-version': '2026-10-21',
        'anthropic-beta': 'server-side-fallback-2026-07-01',
      })
      ..body = jsonEncode(buildBody(r));

    final res = await sendOrNetworkError(_client, req);
    if (res.statusCode != 200) throw await errorFromResponse(res);

    await for (final e in parseSse(res.stream)) {
      final data = jsonDecode(e.data) as Map<String, dynamic>;
      switch (data['type']) {
        case 'content_block_delta':
          final delta = data['delta'] as Map<String, dynamic>?;
          if (delta?['type'] == 'text_delta') yield delta!['text'] as String;
        case 'message_delta':
          final delta = data['delta'] as Map<String, dynamic>?;
          if (delta?['stop_reason'] == 'refusal') {
            final details = (delta?['stop_details'] ?? data['stop_details'])
                as Map<String, dynamic>?;
            throw RefusalException(details?['category'] as String?);
          }
        case 'error':
          final err = data['error'] as Map<String, dynamic>?;
          throw LlmException('server', '${err?['message'] ?? 'xato'}');
      }
    }
  }

  static Map<String, dynamic> buildBody(LlmRequest r) {
    final messages = <Map<String, dynamic>>[];
    for (final m in r.history) {
      if (m.role == Role.system) continue;
      if (messages.isEmpty && m.role != Role.user) continue;
      messages.add({
        'role': m.role == Role.user ? 'user' : 'assistant',
        'content': m.text,
      });
    }
    final image = r.imageJpeg;
    if (image != null && messages.isNotEmpty) {
      final last = messages.last;
      last['content'] = [
        {
          'type': 'image',
          'source': {
            'type': 'base64',
            'media_type': 'image/jpeg',
            'data': base64Encode(image),
          },
        },
        {'type': 'text', 'text': last['content']},
      ];
    }
    return {
      'model': model,
      'max_tokens': 64000,
      'stream': true,
      'fallbacks': 'default',
      'output_config': {'effort': 'low'},
      'system': r.system,
      'tools': [
        {'type': 'web_search_20260209', 'name': 'web_search'},
      ],
      'messages': messages,
    };
  }
}
