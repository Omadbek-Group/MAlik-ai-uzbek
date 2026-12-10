import 'package:flutter_test/flutter_test.dart';
import 'package:malika_app/brain/brain_router.dart';
import 'package:malika_app/knowledge/knowledge_store.dart';
import 'package:malika_app/knowledge/topic_sync.dart';
import 'package:malika_app/settings/settings_store.dart';

import 'support/fakes.dart';
import 'support/knowledge.dart';
import 'support/memory_secret_store.dart';

void main() {
  late FakeProvider gemini;
  late FakeConnectivity net;
  late KnowledgeStore store;
  late SettingsStore settings;
  late TopicSync sync;

  setUp(() async {
    gemini = FakeProvider('gemini', chunks: ['Toshkentda ', 'quyoshli kun']);
    net = FakeConnectivity(online: true, wifi: true);
    store = await openTestStore();
    settings = SettingsStore(MemorySecretStore());
    await settings.setTopics(['Ob-havo', 'Futbol']);
    final router = BrainRouter(
      offline: FakeProvider('offline', ready: false),
      online: {OnlineAi.gemini: gemini},
      settings: settings,
      net: net,
      knowledge: store,
    );
    sync = TopicSync(router, store, net, settings);
  });

  test("Wi-Fi yo'q bo'lsa hech narsa yuklanmaydi", () async {
    net.wifi = false;
    expect(await sync.runOnce(), 0);
    expect(gemini.calls, 0);
  });

  test("har bir mavzu bir marta 'topic' manbasi bilan saqlanadi", () async {
    expect(await sync.runOnce(), 2);
    final hits = await store.search('quyoshli');
    expect(hits.length, 2);
    expect(hits.map((h) => h.source).toSet(), {'topic'});
    expect(hits.map((h) => h.title).toSet(), {'Ob-havo', 'Futbol'});
  });

  test("onlayn AI ishlamasa mavzu saqlanmaydi", () async {
    gemini.ready = false;
    expect(await sync.runOnce(), 0);
    expect(await store.search('quyoshli'), isEmpty);
  });
}
