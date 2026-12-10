import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'pc_link.dart';

/// Kompyuterdagi Malikaga ulanish: QR skanerlash yoki manzilni qo'lda kiritish.
class PcLinkScreen extends StatefulWidget {
  const PcLinkScreen({
    super.key,
    required this.connected,
    required this.initialUrl,
    required this.onConnect,
  });

  final bool connected;
  final String? initialUrl;
  final Future<void> Function(Uri) onConnect;

  @override
  State<PcLinkScreen> createState() => _PcLinkScreenState();
}

class _PcLinkScreenState extends State<PcLinkScreen> {
  late final _url = TextEditingController(text: widget.initialUrl ?? '');
  String? _error;
  bool _scanning = false;

  Future<void> _connect(String raw) async {
    final u = parsePanelUrl(raw);
    if (u == null) {
      setState(() => _error = "Manzil noto'g'ri. Masalan: http://192.168.1.17:5050");
      return;
    }
    setState(() {
      _error = null;
      _scanning = false;
    });
    try {
      await widget.onConnect(u);
      if (mounted) Navigator.of(context).maybePop();
    } on StateError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kompyuterga ulanish')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(widget.connected ? 'Holat: ulangan' : 'Holat: ulanmagan'),
          const SizedBox(height: 8),
          const Text(
            "Kompyuterda Malikani ishga tushiring. Telefon va kompyuter bitta Wi‑Fi'da bo'lsin. "
            'Kompyuter oynasidagi QR kodni skanerlang yoki manzilni kiriting.',
          ),
          const SizedBox(height: 12),
          if (_scanning)
            SizedBox(
              height: 280,
              child: MobileScanner(
                onDetect: (capture) {
                  final raw = capture.barcodes.firstOrNull?.rawValue;
                  if (raw != null) _connect(raw);
                },
              ),
            )
          else
            OutlinedButton.icon(
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('QR kodni skanerlash'),
              onPressed: () => setState(() => _scanning = true),
            ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('pc_url'),
            controller: _url,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(
              labelText: 'Panel manzili',
              hintText: 'http://192.168.1.17:5050',
              errorText: _error,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('pc_connect'),
            onPressed: () => _connect(_url.text),
            child: const Text('Ulanish'),
          ),
        ],
      ),
    );
  }
}
