import 'dart:async';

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
  StreamSubscription<String>? _heard;
  bool _listening = false;

  @override
  void initState() {
    super.initState();
    final voice = ref.read(voiceControllerProvider);
    _heard = voice?.finalTranscripts.listen((t) => ref.read(chatControllerProvider).send(t));
  }

  Future<void> _toggleMic() async {
    final voice = ref.read(voiceControllerProvider);
    if (voice == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Ovozli rejim hali sozlanmagan.")),
      );
      return;
    }
    if (_listening) {
      await voice.stopListening();
    } else {
      await voice.startListening();
    }
    if (mounted) setState(() => _listening = !_listening);
  }

  Future<void> _send(ChatController c) async {
    final text = _input.text;
    _input.clear();
    await c.send(text);
  }

  void _openSettings() {
    final models = ref.read(modelsScreenBuilderProvider);
    final pc = ref.read(pcLinkScreenBuilderProvider);
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => SettingsScreen(
        store: ref.read(settingsStoreProvider),
        onOpenModels: () {
          if (models != null) Navigator.of(context).push(MaterialPageRoute<void>(builder: models));
        },
        onOpenPcLink: pc == null
            ? null
            : () => Navigator.of(context).push(MaterialPageRoute<void>(builder: pc)),
      ),
    ));
  }

  @override
  void dispose() {
    _heard?.cancel();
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
                itemBuilder: (context, i) => _Bubble(
                  message: c.messages[i],
                  onSave: c.saveToKnowledge == null ? null : () => c.save(c.messages[i]),
                ),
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
                      icon: Icon(_listening ? Icons.stop_circle : Icons.mic),
                      tooltip: _listening ? "To'xtatish" : 'Gapirish',
                      onPressed: _toggleMic,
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
  const _Bubble({required this.message, this.onSave});

  final ChatMessage message;
  final VoidCallback? onSave;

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
    final image = message.image;
    final bubble = Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        constraints: const BoxConstraints(maxWidth: 320),
        decoration: BoxDecoration(
          color: mine ? scheme.primaryContainer : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: image == null
            ? Text(message.text)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(image, fit: BoxFit.cover),
                  ),
                  const SizedBox(height: 4),
                  Text(message.text),
                ],
              ),
      ),
    );
    if (mine || onSave == null || image != null) return bubble;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Flexible(child: bubble),
        IconButton(
          icon: const Icon(Icons.bookmark_add_outlined, size: 20),
          tooltip: 'Saqla',
          onPressed: onSave,
        ),
      ],
    );
  }
}
