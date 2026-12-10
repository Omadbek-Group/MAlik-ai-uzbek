import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:malika_app/pc_link/pc_link.dart';

class FakeSocket implements PcSocket {
  Uri? connectedTo;
  final emitted = <(String, Object)>[];
  final _events = StreamController<(String, Object)>.broadcast();
  bool disposed = false;

  @override
  void connect(Uri u) {
    connectedTo = u;
    _events.add(('connect', const <String, Object>{}));
  }

  @override
  void emit(String e, Object d) => emitted.add((e, d));

  @override
  Stream<(String, Object)> get events => _events.stream;

  void serverSends(String e, Object d) => _events.add((e, d));

  @override
  void dispose() => disposed = true;
}

void main() {
  test("ulanmagan holatda sendCommand StateError beradi", () async {
    final link = PcLink(FakeSocket());
    expect(() => link.sendCommand('x'), throwsStateError);
  });

  test("buyruq user_command hodisasi bilan yuboriladi", () async {
    final socket = FakeSocket();
    final link = PcLink(socket);
    await link.connect(Uri.parse('http://192.168.1.17:5050'));

    await link.sendCommand('Telegramni och');

    expect(link.connected, isTrue);
    expect(socket.connectedTo.toString(), 'http://192.168.1.17:5050');
    expect(socket.emitted.single.$1, 'user_command');
    expect(socket.emitted.single.$2, {'text': 'Telegramni och'});
  });

  test("log, command_result va ai_response matnlari logs oqimida chiqadi", () async {
    final socket = FakeSocket();
    final link = PcLink(socket);
    final logs = <String>[];
    link.logs.listen(logs.add);
    await link.connect(Uri.parse('http://pc:5050'));

    socket
      ..serverSends('log', {'tag': 'sys', 'text': 'Mobil panel tayyor'})
      ..serverSends('command_result', {'text': 'Yuborildi: x'})
      ..serverSends('ai_response', {'text': 'Telegram ochildi'})
      ..serverSends('vision_update', {'items': []});
    await Future<void>.delayed(Duration.zero);

    expect(logs, ['Mobil panel tayyor', 'Yuborildi: x', 'Telegram ochildi']);
  });

  test("uzilganda connected false bo'ladi", () async {
    final socket = FakeSocket();
    final link = PcLink(socket);
    await link.connect(Uri.parse('http://pc:5050'));

    socket.serverSends('disconnect', const <String, Object>{});
    await Future<void>.delayed(Duration.zero);

    expect(link.connected, isFalse);
  });

  test("QR matnidan panel manzili olinadi, boshqa matn rad etiladi", () {
    expect(parsePanelUrl('http://192.168.1.17:5050').toString(), 'http://192.168.1.17:5050');
    expect(parsePanelUrl('salom'), isNull);
    expect(parsePanelUrl('ftp://x:1'), isNull);
  });
}
