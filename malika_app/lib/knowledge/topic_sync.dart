import 'dart:async';

import '../brain/brain_router.dart';
import '../brain/connectivity.dart';
import '../brain/llm_provider.dart';
import '../chat/chat_message.dart';
import '../settings/settings_store.dart';
import 'knowledge_store.dart';

/// Ustoz tanlagan mavzular bo'yicha Wi‑Fi'da yangi ma'lumot olib, telefonga saqlaydi.
class TopicSync {
  TopicSync(this._router, this._store, this._net, this._settings, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  final BrainRouter _router;
  final KnowledgeStore _store;
  final Connectivity _net;
  final SettingsStore _settings;
  Timer? _timer;
  bool _running = false;

  static const interval = Duration(hours: 12);

  /// Saqlangan yozuvlar sonini qaytaradi.
  Future<int> runOnce() async {
    if (_running || !await _net.isWifi()) return 0;
    _running = true;
    try {
      var saved = 0;
      for (final topic in await _settings.topics()) {
        final text = await _fetch(topic);
        if (text.isEmpty) continue;
        await _store.add(source: 'topic', title: topic, body: text);
        saved++;
      }
      if (saved > 0) await _settings.setTopicsSyncedAt(_clock());
      return saved;
    } finally {
      _running = false;
    }
  }

  Future<String> _fetch(String topic) async {
    final out = StringBuffer();
    final request = LlmRequest(
      history: [
        ChatMessage(
          id: 'topic',
          role: Role.user,
          text: "«$topic» mavzusidagi eng so'nggi muhim ma'lumotlarni o'zbek tilida "
              "qisqa (10 qatorgacha) yozib ber.",
        ),
      ],
      system: "Sen Malikasan. Faqat aniq faktlar, sanalar bilan yoz.",
    );
    try {
      await for (final e in _router.ask(request, remember: false, onlineOnly: true)) {
        if (e is TextChunk) out.write(e.text);
        if (e is NoProviderAvailable || e is Refused) return '';
      }
    } on LlmException {
      return '';
    }
    return out.toString().trim();
  }

  /// Oxirgi muvaffaqiyatli yangilanishdan 12 soat o'tgan bo'lsagina ishlaydi.
  Future<int> runIfDue() async {
    final last = await _settings.topicsSyncedAt();
    if (last != null && _clock().difference(last) < interval) return 0;
    return runOnce();
  }

  /// Ilova ochilganda va ochiq turganda soatiga bir tekshiradi (har biri `runIfDue`).
  void start() {
    _timer?.cancel();
    unawaited(runIfDue());
    _timer = Timer.periodic(const Duration(hours: 1), (_) => runIfDue());
  }

  void stop() => _timer?.cancel();
}
