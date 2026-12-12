import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/bootstrap.dart';
import 'app/malika_app.dart';
import 'app/startup_error.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Xizmatlar yuklanguncha darhol ekran chiqsin (qora ekran bo'lmasin).
  runApp(const StartupLoadingApp());
  final Services s;
  try {
    s = await Services.create().timeout(const Duration(seconds: 45));
  } catch (e, st) {
    // Qora ekranda qotib qolmasin: nima buzilganini ko'rsatamiz.
    runApp(StartupErrorApp(step: Services.step, error: e, stack: st));
    return;
  }
  runApp(ProviderScope(
    overrides: [
      settingsStoreProvider.overrideWithValue(s.settings),
      chatControllerProvider.overrideWithValue(s.controller),
      modelsScreenBuilderProvider.overrideWithValue(s.modelsScreen),
      voiceControllerProvider.overrideWithValue(s.voice),
      pcLinkScreenBuilderProvider.overrideWithValue(s.pcLinkScreen),
    ],
    child: const MalikaApp(),
  ));
}
