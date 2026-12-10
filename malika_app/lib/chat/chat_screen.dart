import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/malika_app.dart';
import '../settings/settings_screen.dart';
import 'chat_controller.dart';
import 'chat_message.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _input = TextEditingController();

  Future<void> _send(ChatController c) async {
    final text = _input.text;
    _input.clear();
    await c.send(text);
  }

  void _openSettings() {
    final models = ref.read(modelsScreenBuilderProvider);
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => SettingsScreen(
        store: ref.read(settingsStoreProvider),
        onOpenModels: () {
          if (models != null) Navigator.of(context).push(MaterialPageRoute<void>(builder: models));
        },
      ),
    ));
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ref.watch(chatControllerProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Malika'),
        actions: [
          IconButton(icon: const Icon(Icons.settings), tooltip: 'Sozlamalar', onPressed: _openSettings),
        ],
      ),
      body: ListenableBuilder(
        listenable: c,
        builder: (context, _) => Column(
          children: [
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: c.messages.length,
                itemBuilder: (context, i) => _Bubble(message: c.messages[i]),
              ),
            ),
            if (c.busy) const LinearProgressIndicator(minHeight: 2),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                child: Row(
                  children: [
                    IconButton(
                      key: const Key('mic_button'),
                      icon: const Icon(Icons.mic),
                      tooltip: 'Gapirish',
                      onPressed: () {},
                    ),
                    Expanded(
                      child: TextField(
                        key: const Key('chat_input'),
                        controller: _input,
                        decoration: const InputDecoration(
                          hintText: 'Ustoz, nima qilay?',
                          border: OutlineInputBorder(),
                        ),
                        onSubmitted: (_) => _send(c),
                      ),
                    ),
                    IconButton(
                      key: const Key('send_button'),
                      icon: const Icon(Icons.send),
                      tooltip: 'Yuborish',
                      onPressed: c.busy ? null : () => _send(c),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (message.role == Role.system) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(
          message.text,
          textAlign: TextAlign.center,
          style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
        ),
      );
    }
    final mine = message.role == Role.user;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        constraints: const BoxConstraints(maxWidth: 320),
        decoration: BoxDecoration(
          color: mine ? scheme.primaryContainer : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(message.text),
      ),
    );
  }
}
