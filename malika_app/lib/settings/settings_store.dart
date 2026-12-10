import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

enum AiMode { auto, offlineOnly }

enum OnlineAi { gemini, claude }

/// Kalit-qiymat ombori. Ilovada xavfsiz ombor, testlarda xotira ishlatiladi.
abstract class SecretStore {
  Future<String?> read(String k);
  Future<void> write(String k, String? v);
}

class SecureSecretStore implements SecretStore {
  SecureSecretStore([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String k) => _storage.read(key: k);

  @override
  Future<void> write(String k, String? v) =>
      v == null ? _storage.delete(key: k) : _storage.write(key: k, value: v);
}

class SettingsStore {
  SettingsStore(this._secrets);

  final SecretStore _secrets;

  static const _geminiKey = 'gemini_key';
  static const _claudeKey = 'claude_key';
  static const _mode = 'ai_mode';
  static const _preferredOnline = 'preferred_online';
  static const _hfToken = 'hf_token';
  static const _pcUrl = 'pc_url';
  static const _topics = 'topics';
  static const _topicsSyncedAt = 'topics_synced_at';

  Future<String?> geminiKey() => _nonEmpty(_geminiKey);
  Future<String?> claudeKey() => _nonEmpty(_claudeKey);
  Future<void> setGeminiKey(String? v) => _secrets.write(_geminiKey, _clean(v));
  Future<void> setClaudeKey(String? v) => _secrets.write(_claudeKey, _clean(v));

  Future<String?> hfToken() => _nonEmpty(_hfToken);
  Future<void> setHfToken(String? v) => _secrets.write(_hfToken, _clean(v));

  Future<String?> pcUrl() => _nonEmpty(_pcUrl);
  Future<void> setPcUrl(String? v) => _secrets.write(_pcUrl, _clean(v));

  /// Wi‑Fi'da yangilanadigan mavzular.
  Future<List<String>> topics() async {
    final raw = await _secrets.read(_topics);
    if (raw == null) return const [];
    final list = jsonDecode(raw);
    return list is List ? [for (final t in list) if (t is String) t] : const [];
  }

  Future<void> setTopics(List<String> topics) => _secrets.write(
      _topics, jsonEncode([for (final t in topics) if (t.trim().isNotEmpty) t.trim()]));

  Future<DateTime?> topicsSyncedAt() async =>
      DateTime.tryParse(await _secrets.read(_topicsSyncedAt) ?? '');
  Future<void> setTopicsSyncedAt(DateTime t) =>
      _secrets.write(_topicsSyncedAt, t.toIso8601String());

  Future<AiMode> mode() async =>
      _byName(AiMode.values, await _secrets.read(_mode)) ?? AiMode.auto;
  Future<void> setMode(AiMode m) => _secrets.write(_mode, m.name);

  Future<OnlineAi> preferredOnline() async =>
      _byName(OnlineAi.values, await _secrets.read(_preferredOnline)) ??
      OnlineAi.gemini;
  Future<void> setPreferredOnline(OnlineAi a) =>
      _secrets.write(_preferredOnline, a.name);

  Future<String?> _nonEmpty(String k) async {
    final v = await _secrets.read(k);
    return (v == null || v.trim().isEmpty) ? null : v;
  }

  static String? _clean(String? v) =>
      (v == null || v.trim().isEmpty) ? null : v.trim();

  static T? _byName<T extends Enum>(List<T> values, String? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return null;
  }
}
