import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../chat/chat_screen.dart';
import '../settings/settings_store.dart';

final settingsStoreProvider =
    Provider<SettingsStore>((ref) => SettingsStore(SecureSecretStore()));

class MalikaApp extends StatelessWidget {
  const MalikaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Malika',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00B8D4),
          brightness: Brightness.dark,
        ),
      ),
      home: const ChatScreen(),
    );
  }
}
