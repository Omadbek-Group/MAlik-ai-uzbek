import 'package:flutter/material.dart';

import 'settings_store.dart';
import 'topics_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.store,
    required this.onOpenModels,
    this.onOpenPcLink,
  });

  final SettingsStore store;
  final VoidCallback onOpenModels;
  final VoidCallback? onOpenPcLink;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _gemini = TextEditingController();
  final _claude = TextEditingController();
  final _hf = TextEditingController();
  AiMode _mode = AiMode.auto;
  OnlineAi _online = OnlineAi.gemini;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = widget.store;
    _gemini.text = await s.geminiKey() ?? '';
    _claude.text = await s.claudeKey() ?? '';
    _hf.text = await s.hfToken() ?? '';
    _mode = await s.mode();
    _online = await s.preferredOnline();
    if (mounted) setState(() {});
  }

  Future<void> _save() async {
    final s = widget.store;
    await s.setGeminiKey(_gemini.text);
    await s.setClaudeKey(_claude.text);
    await s.setHfToken(_hf.text);
    await s.setMode(_mode);
    await s.setPreferredOnline(_online);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saqlandi')));
    }
  }

  @override
  void dispose() {
    _gemini.dispose();
    _claude.dispose();
    _hf.dispose();
    super.dispose();
  }

  Widget _secret(String key, String label, TextEditingController c) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: TextField(
          key: Key(key),
          controller: c,
          obscureText: true,
          autocorrect: false,
          decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sozlamalar')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _secret('gemini_key', 'Gemini API kaliti', _gemini),
          _secret('claude_key', 'Claude API kaliti', _claude),
          _secret('hf_token', 'Hugging Face tokeni (Gemma yuklash uchun)', _hf),
          const SizedBox(height: 8),
          const Text('Onlayn AI'),
          SegmentedButton<OnlineAi>(
            segments: const [
              ButtonSegment(value: OnlineAi.gemini, label: Text('Gemini')),
              ButtonSegment(value: OnlineAi.claude, label: Text('Claude')),
            ],
            selected: {_online},
            onSelectionChanged: (v) => setState(() => _online = v.first),
          ),
          SwitchListTile(
            key: const Key('offline_only'),
            title: const Text('Faqat internetsiz'),
            subtitle: const Text("Internet bo'lsa ham telefondagi model ishlaydi"),
            value: _mode == AiMode.offlineOnly,
            onChanged: (v) => setState(() => _mode = v ? AiMode.offlineOnly : AiMode.auto),
          ),
          ListTile(
            leading: const Icon(Icons.download),
            title: const Text('Modellar'),
            subtitle: const Text('Internetsiz AI va ovoz modellarini yuklab olish'),
            onTap: widget.onOpenModels,
          ),
          ListTile(
            leading: const Icon(Icons.topic_outlined),
            title: const Text('Mavzular'),
            subtitle: const Text("Wi‑Fi'da yangilanadigan ma'lumotlar"),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => TopicsScreen(store: widget.store),
            )),
          ),
          ListTile(
            leading: const Icon(Icons.computer),
            title: const Text('Kompyuterga ulanish'),
            subtitle: const Text("Kompyuterdagi Malikaga buyruq yuborish"),
            enabled: widget.onOpenPcLink != null,
            onTap: widget.onOpenPcLink,
          ),
          const SizedBox(height: 12),
          FilledButton(key: const Key('save_settings'), onPressed: _save, child: const Text('Saqlash')),
        ],
      ),
    );
  }
}
