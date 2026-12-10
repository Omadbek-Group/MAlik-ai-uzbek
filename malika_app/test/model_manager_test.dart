import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:malika_app/models/model_catalog.dart';
import 'package:malika_app/models/model_manager.dart';

import 'support/fakes.dart';

final _content = utf8.encode('model-bytes-0123456789');
final _hash = sha256.convert(_content).toString();

ModelSpec _spec({String? hash, bool gated = false, int? bytes}) => ModelSpec(
      id: 'test-model',
      title: 'Test',
      purpose: 'test',
      kind: ModelKind.llm,
      gated: gated,
      files: [
        ModelFile(
          path: 'model.bin',
          url: 'https://example.test/model.bin',
          bytes: bytes ?? _content.length,
          sha256: hash,
        ),
      ],
    );

void main() {
  late Directory dir;
  late FakeConnectivity net;
  late List<http.Request> requests;

  ModelManager manager(MockClient client, {String? token}) =>
      ModelManager(client, dir, net, hfToken: () async => token);

  MockClient serve({int status = 200}) => MockClient((req) async {
        requests.add(req);
        final range = req.headers['range'];
        if (range != null) {
          final start = int.parse(range.replaceAll(RegExp(r'[^0-9]'), ''));
          return http.Response.bytes(_content.sublist(start), 206);
        }
        return http.Response.bytes(_content, status);
      });

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('models');
    net = FakeConnectivity();
    requests = [];
  });

  tearDown(() => dir.delete(recursive: true));

  test("Wi-Fi yo'q -> blockedNoWifi", () async {
    net.wifi = false;
    final states = await manager(serve()).download(_spec(hash: _hash)).map((p) => p.state).toList();

    expect(states.last, DownloadState.blockedNoWifi);
    expect(requests, isEmpty);
  });

  test("mobil internetga ruxsat berilsa Wi-Fi'siz ham yuklaydi", () async {
    net.wifi = false;
    final states = await manager(serve())
        .download(_spec(hash: _hash), allowMobileData: true)
        .map((p) => p.state)
        .toList();

    expect(states.last, DownloadState.done);
  });

  test("to'liq yuklash va hash to'g'ri -> done, fileFor qaytaradi", () async {
    final m = manager(serve());
    final last = await m.download(_spec(hash: _hash)).last;

    expect(last.state, DownloadState.done);
    expect(last.received, _content.length);
    final f = await m.fileFor('test-model');
    expect(f, isNotNull);
    expect(await f!.readAsBytes(), _content);
  });

  test("hash noto'g'ri -> failedChecksum, fayl o'chiriladi", () async {
    final m = manager(serve());
    final last = await m.download(_spec(hash: 'a' * 64)).last;

    expect(last.state, DownloadState.failedChecksum);
    expect(await m.fileFor('test-model'), isNull);
    final leftovers = dir.listSync(recursive: true).whereType<File>();
    expect(leftovers, isEmpty);
  });

  test("hash yo'q bo'lsa hajm bo'yicha tekshiriladi", () async {
    final m = manager(serve());
    expect((await m.download(_spec()).last).state, DownloadState.done);

    final wrong = manager(serve());
    await wrong.delete('test-model');
    expect((await wrong.download(_spec(bytes: 999)).last).state, DownloadState.failedChecksum);
  });

  test("part fayl bor -> Range sarlavhasi yuboriladi va davom etadi", () async {
    final part = File('${dir.path}/test-model/model.bin.part');
    await part.create(recursive: true);
    await part.writeAsBytes(_content.sublist(0, 5));

    final m = manager(serve());
    final last = await m.download(_spec(hash: _hash)).last;

    expect(requests.single.headers['range'], 'bytes=5-');
    expect(last.state, DownloadState.done);
    expect(await (await m.fileFor('test-model'))!.readAsBytes(), _content);
  });

  test("yopiq (gated) model: token bo'lsa Authorization yuboriladi", () async {
    final last = await manager(serve(), token: 'hf_x').download(_spec(hash: _hash, gated: true)).last;

    expect(last.state, DownloadState.done);
    expect(requests.single.headers['authorization'], 'Bearer hf_x');
  });

  test("yopiq (gated) model: token yo'q -> failed(hf_token)", () async {
    final last = await manager(serve()).download(_spec(hash: _hash, gated: true)).last;

    expect(last.state, DownloadState.failed);
    expect(last.error, 'hf_token');
    expect(requests, isEmpty);
  });

  test("fayllari yo'q model -> unavailable", () async {
    final empty = ModelSpec(id: 'x', title: 'x', purpose: 'x', kind: ModelKind.tts, files: const []);
    expect((await manager(serve()).download(empty).last).state, DownloadState.unavailable);
  });

  test('server xatosi -> failed', () async {
    final last = await manager(serve(status: 500)).download(_spec(hash: _hash)).last;
    expect(last.state, DownloadState.failed);
  });

  test("katalogda 4 ta model bor va har birining maqsadi yozilgan", () {
    expect(modelCatalog.map((m) => m.id), ['gemma-small', 'gemma-3n', 'vosk-uz', 'mms-uz']);
    for (final m in modelCatalog) {
      expect(m.purpose, isNotEmpty);
      for (final f in m.files) {
        expect(f.sha256 == null || RegExp(r'^[0-9a-f]{64}$').hasMatch(f.sha256!), isTrue, reason: f.path);
      }
    }
  });
}
