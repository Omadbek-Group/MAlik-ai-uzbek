import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/bootstrap.dart';
import 'app/malika_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final s = await Services.create();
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
