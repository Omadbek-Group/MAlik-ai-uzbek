import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../settings/settings_store.dart';
import 'connectivity.dart';
import 'http_errors.dart';
import 'llm_provider.dart';

/// Gemini rasm modeli (Nano Banana 2).
const geminiImageModel = 'gemini-3.1-flash-image';

final _drawRequest = RegExp(
  r"^\s*rasm\s+(?:chiz(?:ib\s+ber)?|yarat)\s*[:,-]?\s*(.+)$",
  caseSensitive: false,
  dotAll: true,
);

/// "Rasm chiz: ..." so'rovidan rasm tavsifini ajratadi, boshqa matn uchun `null`.
String? imagePromptOf(String text) {
  final p = _drawRequest.firstMatch(text)?.group(1)?.trim();
  return p == null || p.isEmpty ? null : p;
}

class ImageGenerator {
  ImageGenerator(this._client, this._settings, this._net);

  final http.Client _client;
  final SettingsStore _settings;
  final Connectivity _net;

  Future<Uint8List> generate(String promptUz) async {
    if (!await _net.isOnline()) {
      throw LlmException('offline', "Rasm chizish uchun internet kerak");
    }
    final key = await _settings.geminiKey();
    if (key == null) throw LlmException('auth', 'Gemini kaliti kiritilmagan');

    final req = http.Request(
      'POST',
      Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/'
          '$geminiImageModel:generateContent'),
    )
      ..headers.addAll({'content-type': 'application/json', 'x-goog-api-key': key})
      ..body = jsonEncode({
        'contents': [
          {
            'role': 'user',
            'parts': [
              {'text': promptUz},
            ],
          },
        ],
        'generationConfig': {
          'responseModalities': ['IMAGE'],
        },
      });

    final res = await sendOrNetworkError(_client, req);
    if (res.statusCode != 200) throw await errorFromResponse(res);
    final json = jsonDecode(await res.stream.bytesToString());
    final candidates = json is Map ? json['candidates'] : null;
    if (candidates is List && candidates.isNotEmpty) {
      final parts = (candidates.first as Map)['content']?['parts'];
      if (parts is List) {
        for (final p in parts) {
          final inline = p is Map ? (p['inlineData'] ?? p['inline_data']) : null;
          final data = inline is Map ? inline['data'] : null;
          if (data is String) return base64Decode(data);
        }
      }
    }
    throw LlmException('server', "Rasm qaytmadi (so'rov rad etilgan bo'lishi mumkin)");
  }
}
