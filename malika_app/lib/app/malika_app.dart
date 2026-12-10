import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../chat/chat_controller.dart';
import '../chat/chat_screen.dart';
import '../settings/settings_store.dart';
import '../voice/voice_controller.dart';

final settingsStoreProvider =
    Provider<SettingsStore>((ref) => SettingsStore(SecureSecretStore()));

/// `main()` da yig'ilgan controller bilan almashtiriladi.
final chatControllerProvider = Provider<ChatController>(
  (ref) => throw UnimplementedError('chatControllerProvider main() da beriladi'),
);

/// Modellar ekrani `main()` da beriladi (testlarda bo'sh).
final modelsScreenBuilderProvider = Provider<WidgetBuilder?>((ref) => null);

/// Kompyuterga ulanish ekrani `main()` da beriladi (testlarda bo'sh).
final pcLinkScreenBuilderProvider = Provider<WidgetBuilder?>((ref) => null);

/// Ovoz (yo'q bo'lsa mikrofon tugmasi faqat xabar ko'rsatadi).
final voiceControllerProvider = Provider<VoiceController?>((ref) => null);

final malikaNavigatorKey = GlobalKey<NavigatorState>();

class MalikaApp extends StatelessWidget {
  const MalikaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Malika',
      navigatorKey: malikaNavigatorKey,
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
