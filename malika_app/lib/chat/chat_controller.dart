import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../actions/action_executor.dart';
import '../actions/action_log.dart';
import '../actions/action_parser.dart';
import '../actions/phone_action.dart';
import '../brain/brain_router.dart';
import '../brain/image_generator.dart';
import '../brain/llm_provider.dart';
import 'chat_message.dart';

const malikaPersona = "Sen Malikasan — o'zbek tilida gapiradigan yordamchi. "
    "Foydalanuvchiga \"Ustoz\" deb murojaat qil. Qisqa va aniq javob ber.";

/// Chat oqimi: xabar → AI → (amal bo'lsa) ruxsat → bajarish → jurnal.
class ChatController extends ChangeNotifier {
  ChatController({
    required this.router,
    required this.confirm,
    required this.executor,
    this.log,
    this.speak,
    this.drawImage,
    this.saveToKnowledge,
  });

  final BrainRouter router;
  final Future<bool> Function(PhoneAction) confirm;
  final ActionExecutor executor;
  final ActionLog? log;

  /// Berilsa, AI javobi ovozda aytiladi.
  final Future<void> Function(String text)? speak;

  /// "Rasm chiz ..." so'rovlari uchun (internet kerak).
  final Future<Uint8List> Function(String prompt)? drawImage;

  /// "Saqla" tugmasi: (sarlavha, matn) ni telefondagi zaxiraga yozadi.
  final Future<void> Function(String title, String body)? saveToKnowledge;

  final List<ChatMessage> messages = [];
  bool busy = false;
  int _next = 0;

  ChatMessage _add(Role role, String text) {
    final m = ChatMessage(id: '${_next++}', role: role, text: text);
    messages.add(m);
    notifyListeners();
    return m;
  }

  /// Kompyuterdagi Malikadan kelgan javobni chatga qo'shadi.
  void addNote(String text) => _add(Role.system, 'Kompyuter: $text');

  Future<void> send(String text, {Uint8List? image}) async {
    final t = text.trim();
    if (t.isEmpty || busy) return;
    busy = true;
    _add(Role.user, t);
    final prompt = drawImage == null ? null : imagePromptOf(t);
    if (prompt != null) {
      await _draw(prompt);
      busy = false;
      notifyListeners();
      return;
    }
    final history = messages.where((m) => m.role != Role.system).toList();
    final ai = _add(Role.ai, '');
    try {
      await for (final e in router.ask(LlmRequest(
        history: history,
        system: '$malikaPersona\n\n$actionsSystemPrompt',
        imageJpeg: image,
      ))) {
        switch (e) {
          case TextChunk(:final text):
            ai.text += text;
          case SwitchedToOffline():
            _add(Role.system, "Internet uzildi — internetsiz rejimda davom etyapman.");
          case Refused():
            ai.text = "Kechirasiz, Ustoz, bu so'rovga javob bera olmayman.";
          case NoProviderAvailable():
            _add(Role.system, "Internet yo'q. Internetsiz ishlash uchun Sozlamalar → Modellar bo'limidan modelni yuklab oling.");
        }
        notifyListeners();
      }
    } on LlmException catch (e) {
      _add(Role.system, 'Xatolik: ${e.message.isEmpty ? e.code : e.message}');
    }
    if (ai.text.isEmpty) {
      messages.remove(ai);
    } else {
      await _handleAction(ai);
    }
    busy = false;
    notifyListeners();
  }

  Future<void> _draw(String prompt) async {
    try {
      final bytes = await drawImage!(prompt);
      final m = _add(Role.ai, prompt);
      m.image = bytes;
    } on LlmException catch (e) {
      _add(Role.system, 'Rasm chizilmadi: ${e.message.isEmpty ? e.code : e.message}');
    }
  }

  /// AI javobini (oldidagi savol sarlavhasi bilan) zaxiraga saqlaydi.
  Future<void> save(ChatMessage ai) async {
    final store = saveToKnowledge;
    if (store == null || ai.role != Role.ai || ai.text.isEmpty) return;
    final i = messages.indexOf(ai);
    var title = ai.text;
    for (var j = i - 1; j >= 0; j--) {
      if (messages[j].role == Role.user) {
        title = messages[j].text;
        break;
      }
    }
    if (title.length > 80) title = title.substring(0, 80);
    await store(title, ai.text);
    _add(Role.system, "Telefonga saqlandi — internetsiz ham eslayman.");
  }

  Future<void> _handleAction(ChatMessage ai) async {
    final parsed = parseAiReply(ai.text);
    final action = parsed.action;
    if (parsed.text.isNotEmpty) await speak?.call(parsed.text);
    if (action == null) return;
    ai.text = parsed.text;
    if (ai.text.isEmpty) messages.remove(ai);
    notifyListeners();

    final allowed = await confirm(action);
    if (!allowed) {
      await log?.record(action, false);
      _add(Role.system, 'Bekor qilindi.');
      return;
    }
    final res = await executor.run(action);
    await log?.record(action, true, error: res.ok ? null : res.messageUz);
    _add(Role.system, res.messageUz);
  }
}
