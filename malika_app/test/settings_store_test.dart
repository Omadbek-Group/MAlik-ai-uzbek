import 'package:flutter_test/flutter_test.dart';
import 'package:malika_app/settings/settings_store.dart';

import 'support/memory_secret_store.dart';

void main() {
  test("kalit saqlanadi va o'chiriladi", () async {
    final store = SettingsStore(MemorySecretStore());

    await store.setClaudeKey('k');
    expect(await store.claudeKey(), 'k');

    await store.setClaudeKey(null);
    expect(await store.claudeKey(), isNull);
  });

  test('standart rejim auto', () async {
    final store = SettingsStore(MemorySecretStore());
    expect(await store.mode(), AiMode.auto);
  });

  test("rejim va onlayn AI tanlovi saqlanadi", () async {
    final secrets = MemorySecretStore();
    await SettingsStore(secrets).setMode(AiMode.offlineOnly);
    await SettingsStore(secrets).setPreferredOnline(OnlineAi.claude);

    final again = SettingsStore(secrets);
    expect(await again.mode(), AiMode.offlineOnly);
    expect(await again.preferredOnline(), OnlineAi.claude);
  });

  test("Hugging Face tokeni saqlanadi", () async {
    final store = SettingsStore(MemorySecretStore());
    expect(await store.hfToken(), isNull);
    await store.setHfToken(' hf_abc ');
    expect(await store.hfToken(), 'hf_abc');
  });

  test("kompyuter manzili saqlanadi", () async {
    final store = SettingsStore(MemorySecretStore());
    await store.setPcUrl('http://192.168.1.17:5050');
    expect(await store.pcUrl(), 'http://192.168.1.17:5050');
  });

  test("mavzular ro'yxati saqlanadi, bo'shlari tashlanadi", () async {
    final store = SettingsStore(MemorySecretStore());
    expect(await store.topics(), isEmpty);
    await store.setTopics(['Ob-havo', '  ', 'Futbol yangiliklari']);
    expect(await store.topics(), ['Ob-havo', 'Futbol yangiliklari']);
  });
}
