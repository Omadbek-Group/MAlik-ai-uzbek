import 'dart:async';

import 'package:socket_io_client/socket_io_client.dart' as io;

/// Socket.IO ulanishi (testlarda soxtasi ishlatiladi).
abstract class PcSocket {
  void connect(Uri u);
  void emit(String e, Object d);
  Stream<(String, Object)> get events;
  void dispose();
}

/// QR yoki qo'lda kiritilgan matndan panel manzilini oladi.
Uri? parsePanelUrl(String raw) {
  final u = Uri.tryParse(raw.trim());
  if (u == null || !(u.scheme == 'http' || u.scheme == 'https') || u.host.isEmpty) return null;
  return u;
}

/// Kompyuterdagi Malikaning mobil paneliga (`mobile_panel.py`, 5050-port) ulanish.
class PcLink {
  PcLink(this._socket) {
    _sub = _socket.events.listen(_onEvent);
  }

  final PcSocket _socket;
  late final StreamSubscription<(String, Object)> _sub;
  final _logs = StreamController<String>.broadcast();
  Completer<void>? _connecting;
  bool _connected = false;

  static const _textEvents = {'log', 'command_result', 'ai_response'};

  bool get connected => _connected;
  Stream<String> get logs => _logs.stream;

  void _onEvent((String, Object) e) {
    final (name, data) = e;
    if (name == 'connect') {
      _connected = true;
      _connecting?.complete();
      _connecting = null;
    } else if (name == 'disconnect') {
      _connected = false;
    } else if (_textEvents.contains(name) && data is Map) {
      final t = data['text'];
      if (t is String && t.isNotEmpty) _logs.add(t);
    }
  }

  Future<void> connect(Uri panelUrl, {Duration timeout = const Duration(seconds: 8)}) {
    final c = _connecting = Completer<void>();
    _socket.connect(panelUrl);
    return c.future.timeout(timeout, onTimeout: () {
      _connecting = null;
      throw StateError('Kompyuterga ulanib bo\'lmadi');
    });
  }

  Future<void> sendCommand(String text) async {
    if (!_connected) throw StateError('Kompyuter ulanmagan');
    _socket.emit('user_command', {'text': text});
  }

  Future<void> dispose() async {
    await _sub.cancel();
    _socket.dispose();
    await _logs.close();
  }
}

/// `socket_io_client` asosidagi haqiqiy ulanish.
class IoPcSocket implements PcSocket {
  io.Socket? _s;
  final _events = StreamController<(String, Object)>.broadcast();

  @override
  Stream<(String, Object)> get events => _events.stream;

  @override
  void connect(Uri u) {
    _s?.dispose();
    final s = _s = io.io(
      u.toString(),
      io.OptionBuilder().setTransports(['websocket']).disableAutoConnect().build(),
    );
    s.onConnect((_) => _events.add(('connect', const <String, Object>{})));
    s.onDisconnect((_) => _events.add(('disconnect', const <String, Object>{})));
    s.onAny((event, data) => _events.add((event, data ?? const <String, Object>{})));
    s.connect();
  }

  @override
  void emit(String e, Object d) => _s?.emit(e, d);

  @override
  void dispose() {
    _s?.dispose();
    _s = null;
  }
}
