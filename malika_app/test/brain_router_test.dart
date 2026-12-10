import 'package:flutter_test/flutter_test.dart';
import 'package:malika_app/brain/brain_router.dart';
import 'package:malika_app/brain/llm_provider.dart';
import 'package:malika_app/settings/settings_store.dart';

import 'support/fakes.dart';
import 'support/memory_secret_store.dart';

void main() {
  late FakeProvider offline;
  late FakeProvider claude;
  late FakeProvider gemini;
  late FakeConnectivity net;
  late SettingsStore settings;

  BrainRouter router() => BrainRouter(
        offline: offline,
        online: {OnlineAi.claude: claude, OnlineAi.gemini: gemini},
        settings: settings,
        net: net,
      );

  final request = LlmRequest(history: const [], system: 'test');

  setUp(() async {
    offline = FakeProvider('offline', chunks: ['offline javob']);
    claude = FakeProvider('claude', chunks: ['Sal', 'om']);
    gemini = FakeProvider('gemini', chunks: ['gemini']);
    net = FakeConnectivity();
    settings = SettingsStore(MemorySecretStore());
    await settings.setPreferredOnline(OnlineAi.claude);
  });

  test('internet va kalit bor -> claude', () async {
    final events = await router().ask(request).toList();

    expect(events.whereType<TextChunk>().map((e) => e.text), ['Sal', 'om']);
    expect(claude.calls, 1);
    expect(offline.calls, 0);
  });

  test("internet yo'q -> offline", () async {
    net.online = false;
    final events = await router().ask(request).toList();

    expect(events.whereType<TextChunk>().map((e) => e.text), ['offline javob']);
    expect(claude.calls, 0);
  });

  test("offlineOnly rejimi internet bo'lsa ham offline", () async {
    await settings.setMode(AiMode.offlineOnly);
    final events = await router().ask(request).toList();

    expect(events.whereType<TextChunk>().map((e) => e.text), ['offline javob']);
    expect(claude.calls, 0);
  });

  test("tanlangan onlayn AI tayyor bo'lmasa (kalit yo'q) -> offline", () async {
    claude.ready = false;
    final events = await router().ask(request).toList();

    expect(events.whereType<TextChunk>().map((e) => e.text), ['offline javob']);
  });

  test("onlayn oqim o'rtada uzilsa offline davom etadi", () async {
    claude.failAfter = 1;
    final events = await router().ask(request).toList();

    expect(events, hasLength(3));
    expect((events[0] as TextChunk).text, 'Sal');
    expect(events[1], isA<SwitchedToOffline>());
    expect((events[2] as TextChunk).text, 'offline javob');
  });

  test("rad etilsa (refusal) Refused chiqadi va offline'ga o'tilmaydi", () async {
    claude.error = RefusalException('cyber');
    final events = await router().ask(request).toList();

    expect(events, [isA<Refused>()]);
    expect((events.single as Refused).category, 'cyber');
    expect(offline.calls, 0);
  });

  test('hech biri tayyor emas -> NoProviderAvailable', () async {
    net.online = false;
    offline.ready = false;
    final events = await router().ask(request).toList();

    expect(events, [isA<NoProviderAvailable>()]);
  });
}
