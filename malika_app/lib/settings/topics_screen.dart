import 'package:flutter/material.dart';

import 'settings_store.dart';

/// Wi‑Fi'da har 12 soatda yangilanadigan mavzular ro'yxati.
class TopicsScreen extends StatefulWidget {
  const TopicsScreen({super.key, required this.store});

  final SettingsStore store;

  @override
  State<TopicsScreen> createState() => _TopicsScreenState();
}

class _TopicsScreenState extends State<TopicsScreen> {
  final _input = TextEditingController();
  List<String> _topics = const [];

  @override
  void initState() {
    super.initState();
    widget.store.topics().then((t) {
      if (mounted) setState(() => _topics = t);
    });
  }

  Future<void> _set(List<String> t) async {
    await widget.store.setTopics(t);
    final saved = await widget.store.topics();
    if (mounted) setState(() => _topics = saved);
  }

  Future<void> _add() async {
    final t = _input.text.trim();
    if (t.isEmpty || _topics.contains(t)) return;
    _input.clear();
    await _set([..._topics, t]);
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mavzular')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            "Malika bu mavzular bo'yicha Wi‑Fi'da yangi ma'lumot olib, telefonga saqlaydi. "
            "Internet bo'lmaganda ham ulardan foydalanadi.",
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('topic_input'),
                  controller: _input,
                  decoration: const InputDecoration(
                    hintText: 'Masalan: Ob-havo Toshkent',
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => _add(),
                ),
              ),
              IconButton(key: const Key('topic_add'), icon: const Icon(Icons.add), onPressed: _add),
            ],
          ),
          for (final t in _topics)
            ListTile(
              title: Text(t),
              trailing: IconButton(
                key: Key('topic_delete_$t'),
                icon: const Icon(Icons.delete_outline),
                tooltip: "O'chirish",
                onPressed: () => _set([..._topics]..remove(t)),
              ),
            ),
        ],
      ),
    );
  }
}
