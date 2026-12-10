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
  });

  final LlmProvider offline;
  final Map<OnlineAi, LlmProvider> online;
  final SettingsStore settings;
  final Connectivity net;

  Stream<BrainEvent> ask(LlmRequest r) async* {
    final provider = await _pickOnline();
    if (provider != null) {
      try {
        await for (final chunk in provider.generate(r)) {
          yield TextChunk(chunk);
        }
        return;
      } on RefusalException catch (e) {
        yield Refused(e.category);
        return;
      } on LlmException catch (e) {
        yield SwitchedToOffline(e.message.isEmpty ? e.code : e.message);
      }
    }

    if (!await offline.isReady()) {
      yield const NoProviderAvailable();
      return;
    }
    await for (final chunk in offline.generate(r)) {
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
}
