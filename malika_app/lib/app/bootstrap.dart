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
import '../brain/image_generator.dart';
import '../chat/chat_controller.dart';
import '../knowledge/knowledge_store.dart';
import '../knowledge/topic_sync.dart';
import '../models/model_catalog.dart';
import '../models/model_manager.dart';
import '../models/models_screen.dart';
import '../pc_link/pc_link.dart';
import '../pc_link/pc_link_screen.dart';
import '../settings/settings_store.dart';
import '../voice/speech_input.dart';
import '../voice/gemini_voice.dart';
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
    required this.pc,
  });

  final SettingsStore settings;
  final ChatController controller;
  final ModelManager models;
  final VoiceController voice;
  final PcLink pc;

  /// Ishga tushishning qaysi bosqichida turgani (xato ekranida ko'rsatiladi).
  static String step = 'boshlanish';

  static Future<Services> create() async {
    final settings = SettingsStore(SecureSecretStore());
    // Internetsiz AI ishga tushmasa ham ilova ochilsin: onlayn AI ishlayveradi.
    step = 'internetsiz AI (LiteRT-LM)';
    try {
      await FlutterEdgeAi.initialize(
        inferenceEngines: const [LiteRtLmEngine()],
        huggingFaceToken: await settings.hfToken(),
      ).timeout(const Duration(seconds: 20));
    } catch (e, st) {
      debugPrint('FlutterEdgeAi.initialize xato: $e\n$st');
    }
    step = 'ilova papkasi';
    final support = await getApplicationSupportDirectory();
    final client = http.Client();
    final net = PlusConnectivity();
    final models = ModelManager(client, Directory('${support.path}/models'), net,
        hfToken: settings.hfToken);
    step = "ma'lumotlar bazasi";
    final knowledge = await KnowledgeStore.open('${support.path}/knowledge.db');
    final log = await ActionLog.open(knowledge.database);
    step = 'xizmatlar';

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
      BestVoiceOutput(
        GeminiVoiceOutput(client, settings, net, AudioPlayersSink()),
        SystemTtsOutput(),
      ),
    );
    final pc = PcLink(IoPcSocket());
    final controller = ChatController(
      router: router,
      confirm: (a) async {
        final ctx = malikaNavigatorKey.currentContext;
        return ctx != null && await const PermissionGate().confirm(ctx, a);
      },
      executor: AndroidActionExecutor(sendToPc: (cmd) async {
        if (!pc.connected) return false;
        await pc.sendCommand(cmd);
        return true;
      }),
      log: log,
      speak: voice.say,
      drawImage: ImageGenerator(client, settings, net).generate,
      saveToKnowledge: (title, body) =>
          knowledge.add(source: 'saved', title: title, body: body),
    );
    TopicSync(router, knowledge, net, settings).start();
    pc.logs.listen(controller.addNote);
    step = 'sozlamalar';
    final savedPc = parsePanelUrl(await settings.pcUrl() ?? '');
    if (savedPc != null) {
      // Saqlangan kompyuterga jimgina ulanishga urinadi; bo'lmasa — keyinroq qo'lda.
      pc.connect(savedPc).catchError((Object _) {});
    }
    return Services(
        settings: settings, controller: controller, models: models, voice: voice, pc: pc);
  }

  WidgetBuilder get pcLinkScreen => (_) => FutureBuilder<String?>(
        future: settings.pcUrl(),
        builder: (context, snap) => snap.connectionState != ConnectionState.done
            ? const Scaffold(body: Center(child: CircularProgressIndicator()))
            : PcLinkScreen(
                connected: pc.connected,
                initialUrl: snap.data,
                onConnect: (u) async {
                  await pc.connect(u);
                  await settings.setPcUrl(u.toString());
                },
              ),
      );

  WidgetBuilder get modelsScreen => (_) => ModelsScreen(
        catalog: modelCatalog,
        isInstalled: (m) async => await models.fileFor(m.id) != null,
        onDownload: (m) => models.download(m).drain<void>(),
      );
}
