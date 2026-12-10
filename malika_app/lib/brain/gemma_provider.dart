import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_edge_ai/flutter_edge_ai.dart';

import '../chat/chat_message.dart';
import 'llm_provider.dart';

/// Telefondagi model dvigateli (testlarda soxtasi ishlatiladi).
abstract class GemmaEngine {
  Future<void> load(String path, {required bool vision});
  Stream<String> reply({required String system, required String text, Uint8List? image});
}

/// Internetsiz Gemma: rasmni tushunadigan `gemma-3n` bo'lsa o'sha, aks holda `gemma-small`.
class GemmaProvider implements LlmProvider {
  GemmaProvider(this._engine, this._fileFor);

  final GemmaEngine _engine;
  final Future<File?> Function(String id) _fileFor;
  String? _loaded;

  @override
  String get id => 'offline';

  @override
  Future<bool> isReady() async =>
      await _fileFor('gemma-3n') != null || await _fileFor('gemma-small') != null;

  @override
  Stream<String> generate(LlmRequest r) async* {
    final vision = await _fileFor('gemma-3n');
    final file = vision ?? await _fileFor('gemma-small');
    if (file == null) throw LlmException('no_model', 'Internetsiz model yuklanmagan');
    if (r.imageJpeg != null && vision == null) {
      throw LlmException('no_vision', "Rasmni tushunish uchun Gemma 3n modelini yuklab oling");
    }
    if (_loaded != file.path) {
      await _engine.load(file.path, vision: vision != null);
      _loaded = file.path;
    }
    final last = r.history.lastWhere(
      (m) => m.role == Role.user,
      orElse: () => ChatMessage(id: '', role: Role.user, text: ''),
    );
    yield* _engine.reply(system: r.system, text: last.text, image: r.imageJpeg);
  }
}

/// `flutter_edge_ai` + LiteRT-LM orqali haqiqiy dvigatel (faqat Android/iOS).
class EdgeAiGemmaEngine implements GemmaEngine {
  InferenceModel? _model;

  @override
  Future<void> load(String path, {required bool vision}) async {
    await _model?.close();
    await FlutterEdgeAi.installModel(
      modelType: ModelType.gemmaIt,
      fileType: ModelFileType.litertlm,
    ).fromFile(path).install();
    _model = await FlutterEdgeAi.getActiveModel(maxTokens: 4096, supportImage: vision);
  }

  @override
  Stream<String> reply({required String system, required String text, Uint8List? image}) async* {
    final model = _model;
    if (model == null) throw LlmException('no_model', 'Model yuklanmagan');
    final chat = await model.openChat(
      systemInstruction: system,
      supportImage: image != null,
      maxOutputTokens: 1024,
    );
    try {
      await chat.addQueryChunk(
        image == null
            ? Message.text(text: text, isUser: true)
            : Message.withImage(text: text, imageBytes: image, isUser: true),
      );
      await for (final r in chat.generateChatResponseAsync()) {
        if (r is TextResponse) yield r.token;
      }
    } finally {
      await chat.close();
    }
  }
}
