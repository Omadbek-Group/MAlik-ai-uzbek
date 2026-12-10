import 'package:flutter/material.dart';

import 'model_catalog.dart';

String formatMb(int bytes) => '${(bytes / (1024 * 1024)).round()} MB';

/// Yuklab olinadigan modellar ro'yxati.
class ModelsScreen extends StatelessWidget {
  const ModelsScreen({
    super.key,
    required this.catalog,
    required this.isInstalled,
    required this.onDownload,
  });

  final List<ModelSpec> catalog;
  final Future<bool> Function(ModelSpec) isInstalled;
  final void Function(ModelSpec) onDownload;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Modellar')),
      body: ListView(
        children: [
          for (final m in catalog)
            FutureBuilder<bool>(
              future: isInstalled(m),
              builder: (context, snap) => ListTile(
                title: Text(m.title),
                subtitle: Text(
                  m.available
                      ? '${m.purpose}\n${formatMb(m.bytes)} · '
                          "telefonda kamida ${formatMb((m.bytes * 1.2).round())} bo'sh joy bo'lsin"
                      : m.purpose,
                ),
                isThreeLine: m.available,
                trailing: !m.available
                    ? const Text('Tez orada')
                    : snap.data == true
                        ? const Icon(Icons.check_circle)
                        : TextButton(
                            key: Key('download_${m.id}'),
                            onPressed: () => onDownload(m),
                            child: const Text('Yuklab olish'),
                          ),
              ),
            ),
        ],
      ),
    );
  }
}
