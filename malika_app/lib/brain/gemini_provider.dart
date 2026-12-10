import 'dart:convert';

import 'package:http/http.dart' as http;

import '../chat/chat_message.dart';
import '../settings/settings_store.dart';
import 'http_errors.dart';
import 'llm_provider.dart';
import 'sse.dart';

/// Google Gemini API (oqimli).
class GeminiProvider implements LlmProvider {
  GeminiProvider(this._client, this._settings);

  final http.Client _client;
  final SettingsStore _settings;

  static const model = 'gemini-2.0-flash';

  @override
  String get id => 'gemini';

  @override
  Future<bool> isReady() async => await _settings.geminiKey() != null;

  @override
  Stream<String> generate(LlmRequest r) async* {
    final key = await _settings.geminiKey();
    if (key == null) throw LlmException('auth', 'Gemini kaliti kiritilmagan');

    final url = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/'
      '$model:streamGenerateContent?alt=sse',
    );
    final req = http.Request('POST', url)
      ..headers.addAll({'content-type': 'application/json', 'x-goog-api-key': key})
      ..body = jsonEncode(_body(r));

    final res = await sendOrNetworkError(_client, req);
    if (res.statusCode != 200) throw await errorFromResponse(res);

    await for (final e in parseSse(res.stream)) {
      final data = jsonDecode(e.data) as Map<String, dynamic>;
      final candidates = data['candidates'] as List?;
      if (candidates == null || candidates.isEmpty) continue;
      final parts = (candidates.first['content']?['parts'] as List?) ?? const [];
      for (final p in parts) {
        final t = p['text'];
        if (t is String && t.isNotEmpty) yield t;
      }
    }
  }

  Map<String, dynamic> _body(LlmRequest r) {
    final contents = <Map<String, dynamic>>[];
    for (final m in r.history) {
      if (m.role == Role.system) continue;
      contents.add({
        'role': m.role == Role.user ? 'user' : 'model',
        'parts': <Map<String, dynamic>>[
          {'text': m.text},
        ],
      });
    }
    final image = r.imageJpeg;
    if (image != null && contents.isNotEmpty) {
      (contents.last['parts'] as List).insert(0, {
        'inline_data': {'mime_type': 'image/jpeg', 'data': base64Encode(image)},
      });
    }
    return {
      'systemInstruction': {
        'parts': [
          {'text': r.system},
        ],
      },
      'contents': contents,
      'tools': [
        {'google_search': <String, dynamic>{}},
      ],
    };
  }
}
