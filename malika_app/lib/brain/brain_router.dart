import '../chat/chat_message.dart';
import '../knowledge/context_builder.dart';
import '../knowledge/knowledge_store.dart';
import '../settings/settings_store.dart';
import 'connectivity.dart';
import 'llm_provider.dart';

sealed class BrainEvent {
  const BrainEvent();
}

class TextChunk extends BrainEvent {
  const TextChunk(this.text);
  final String text;
}

class SwitchedToOffline extends BrainEvent {
  const SwitchedToOffline(this.reason);
  final String reason;
}

class Refused extends BrainEvent {
  const Refused(this.category);
  final String? category;
}

class NoProviderAvailable extends BrainEvent {
  const NoProviderAvailable();
}

/// Qaysi AI javob berishini tanlaydi: onlayn (Gemini/Claude) yoki internetsiz.
class BrainRouter {
  BrainRouter({
    required this.offline,
    required this.online,
    required this.settings,
    required this.net,
    this.knowledge,
  });

  final LlmProvider offline;
  final Map<OnlineAi, LlmProvider> online;
  final SettingsStore settings;
  final Connectivity net;

  /// Berilsa: onlayn javoblar saqlanadi, internetsiz so'rovlarga qo'shiladi.
  final KnowledgeStore? knowledge;

  /// [remember]: onlayn javobni zaxiraga yozish. [onlineOnly]: internetsiz modelga o'tmaslik.
  Stream<BrainEvent> ask(LlmRequest r, {bool remember = true, bool onlineOnly = false}) async* {
    final provider = await _pickOnline();
    if (provider == null && onlineOnly) {
      yield const NoProviderAvailable();
      return;
    }
    if (provider != null) {
      final answer = StringBuffer();
      try {
        await for (final chunk in provider.generate(r)) {
          answer.write(chunk);
          yield TextChunk(chunk);
        }
        if (remember) await _remember(r, answer.toString());
        return;
      } on RefusalException catch (e) {
        yield Refused(e.category);
        return;
      } on LlmException catch (e) {
        if (onlineOnly) {
          yield const NoProviderAvailable();
          return;
        }
        yield SwitchedToOffline(e.message.isEmpty ? e.code : e.message);
      }
    }

    if (!await offline.isReady()) {
      yield const NoProviderAvailable();
      return;
    }
    await for (final chunk in offline.generate(await _withKnowledge(r))) {
      yield TextChunk(chunk);
    }
  }

  Future<LlmProvider?> _pickOnline() async {
    if (await settings.mode() == AiMode.offlineOnly) return null;
    if (!await net.isOnline()) return null;
    final p = online[await settings.preferredOnline()];
    if (p == null || !await p.isReady()) return null;
    return p;
  }

  String _question(LlmRequest r) {
    for (final m in r.history.reversed) {
      if (m.role == Role.user) return m.text;
    }
    return '';
  }

  Future<void> _remember(LlmRequest r, String answer) async {
    final q = _question(r);
    if (knowledge == null || q.isEmpty || answer.isEmpty) return;
    final title = q.length <= 80 ? q : q.substring(0, 80);
    await knowledge!.add(source: 'online', title: title, body: answer);
  }

  Future<LlmRequest> _withKnowledge(LlmRequest r) async {
    if (knowledge == null) return r;
    final hits = await knowledge!.search(_question(r));
    if (hits.isEmpty) return r;
    return LlmRequest(
      history: r.history,
      system: buildSystemPrompt(r.system, hits),
      imageJpeg: r.imageJpeg,
    );
  }
}
