import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../actions/action_executor.dart';
import '../actions/action_log.dart';
import '../actions/permission_gate.dart';
import '../brain/brain_router.dart';
import '../brain/claude_provider.dart';
import '../brain/connectivity.dart';
import '../brain/gemini_provider.dart';
import '../brain/gemma_provider.dart';
import '../chat/chat_controller.dart';
import '../knowledge/knowledge_store.dart';
import '../models/model_catalog.dart';
import '../models/model_manager.dart';
import '../models/models_screen.dart';
import '../settings/settings_store.dart';
import '../voice/speech_input.dart';
import '../voice/speech_output.dart';
import '../voice/voice_controller.dart';
import 'malika_app.dart';

/// Haqiqiy xizmatlar (telefonda).
class Services {
  Services({
    required this.settings,
    required this.controller,
    required this.models,
    required this.voice,
  });

  final SettingsStore settings;
  final ChatController controller;
  final ModelManager models;
  final VoiceController voice;

  static Future<Services> create() async {
    final settings = SettingsStore(SecureSecretStore());
    await FlutterEdgeAi.initialize(
      inferenceEngines: const [LiteRtLmEngine()],
      huggingFaceToken: await settings.hfToken(),
    );
    final support = await getApplicationSupportDirectory();
    final client = http.Client();
    final net = PlusConnectivity();
    final models = ModelManager(client, Directory('${support.path}/models'), net,
        hfToken: settings.hfToken);
    final knowledge = await KnowledgeStore.open('${support.path}/knowledge.db');
    final log = await ActionLog.open(knowledge.database);

    final router = BrainRouter(
      offline: GemmaProvider(EdgeAiGemmaEngine(), models.fileFor),
      online: {
        OnlineAi.gemini: GeminiProvider(client, settings),
        OnlineAi.claude: ClaudeProvider(client, settings),
      },
      settings: settings,
      net: net,
      knowledge: knowledge,
    );
    final voice = VoiceController(
      SherpaSpeechInput(() async =>
          await models.fileFor('vosk-uz') == null ? null : models.dirFor('vosk-uz')),
      SystemTtsOutput(),
    );
    final controller = ChatController(
      router: router,
      confirm: (a) async {
        final ctx = malikaNavigatorKey.currentContext;
        return ctx != null && await const PermissionGate().confirm(ctx, a);
      },
      executor: AndroidActionExecutor(),
      log: log,
      speak: voice.say,
    );
    return Services(settings: settings, controller: controller, models: models, voice: voice);
  }

  WidgetBuilder get modelsScreen => (_) => ModelsScreen(
        catalog: modelCatalog,
        isInstalled: (m) async => await models.fileFor(m.id) != null,
        onDownload: (m) => models.download(m).drain<void>(),
      );
}
