import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import '../brain/connectivity.dart';
import 'model_catalog.dart';

enum DownloadState { running, done, failedChecksum, blockedNoWifi, failed, unavailable }

class DownloadProgress {
  const DownloadProgress(this.received, this.total, this.state, [this.error]);

  final int received;
  final int total;
  final DownloadState state;

  /// Masalan: `hf_token`, `http_500`, `network`.
  final String? error;
}

/// Modellarni o'rnatilgandan keyin yuklab oladi: Wi‑Fi, davom ettirish, SHA‑256.
class ModelManager {
  ModelManager(this._client, this._root, this._net, {Future<String?> Function()? hfToken})
      : _hfToken = hfToken;

  final http.Client _client;
  final Directory _root;
  final Connectivity _net;
  final Future<String?> Function()? _hfToken;

  static const _marker = '.complete';

  Directory dirFor(String id) => Directory('${_root.path}/$id');

  Future<File?> fileFor(String id) async {
    final dir = dirFor(id);
    if (!await File('${dir.path}/$_marker').exists()) return null;
    final main = _byId(id)?.files.first.path ?? await _firstFileName(dir);
    if (main == null) return null;
    final f = File('${dir.path}/$main');
    return await f.exists() ? f : null;
  }

  Future<void> delete(String id) async {
    final d = dirFor(id);
    if (await d.exists()) await d.delete(recursive: true);
  }

  Stream<DownloadProgress> download(ModelSpec m, {bool allowMobileData = false}) async* {
    final total = m.bytes;
    if (!m.available) {
      yield DownloadProgress(0, 0, DownloadState.unavailable);
      return;
    }
    if (!allowMobileData && !await _net.isWifi()) {
      yield DownloadProgress(0, total, DownloadState.blockedNoWifi);
      return;
    }
    final headers = <String, String>{};
    if (m.gated) {
      final token = await _hfToken?.call();
      if (token == null || token.isEmpty) {
        yield DownloadProgress(0, total, DownloadState.failed, 'hf_token');
        return;
      }
      headers['authorization'] = 'Bearer $token';
    }

    final dir = dirFor(m.id);
    await dir.create(recursive: true);
    await _manifestOf(m, dir);

    var doneBytes = 0;
    for (final f in m.files) {
      final target = File('${dir.path}/${f.path}');
      if (await target.exists() && await target.length() == f.bytes) {
        doneBytes += f.bytes;
        continue;
      }
      final part = File('${target.path}.part');
      await part.parent.create(recursive: true);
      var have = await part.exists() ? await part.length() : 0;

      final req = http.Request('GET', Uri.parse(f.url))..headers.addAll(headers);
      if (have > 0) req.headers['range'] = 'bytes=$have-';

      http.StreamedResponse res;
      try {
        res = await _client.send(req);
      } on Exception {
        yield DownloadProgress(doneBytes + have, total, DownloadState.failed, 'network');
        return;
      }
      if (res.statusCode != 200 && res.statusCode != 206) {
        yield DownloadProgress(doneBytes + have, total, DownloadState.failed, 'http_${res.statusCode}');
        return;
      }
      if (res.statusCode == 200) have = 0;

      final sink = part.openWrite(mode: have > 0 ? FileMode.append : FileMode.write);
      try {
        await for (final chunk in res.stream) {
          sink.add(chunk);
          have += chunk.length;
          yield DownloadProgress(doneBytes + have, total, DownloadState.running);
        }
      } on Exception {
        await sink.close();
        yield DownloadProgress(doneBytes + have, total, DownloadState.failed, 'network');
        return;
      }
      await sink.close();

      if (!await _verify(part, f)) {
        await delete(m.id);
        yield DownloadProgress(0, total, DownloadState.failedChecksum);
        return;
      }
      await part.rename(target.path);
      doneBytes += f.bytes;
    }

    await File('${dir.path}/$_marker').writeAsString(DateTime.now().toIso8601String());
    yield DownloadProgress(total, total, DownloadState.done);
  }

  Future<bool> _verify(File f, ModelFile spec) async {
    if (await f.length() != spec.bytes) return false;
    if (spec.sha256 == null) return true;
    final digest = await sha256.bind(f.openRead()).first;
    return digest.toString() == spec.sha256!.toLowerCase();
  }

  /// Katalogdan tashqari (test) modellar uchun asosiy fayl nomini saqlaydi.
  Future<void> _manifestOf(ModelSpec m, Directory dir) =>
      File('${dir.path}/.main').writeAsString(m.files.first.path);

  Future<String?> _firstFileName(Directory dir) async {
    final f = File('${dir.path}/.main');
    return await f.exists() ? f.readAsString() : null;
  }

  ModelSpec? _byId(String id) {
    for (final m in modelCatalog) {
      if (m.id == id) return m;
    }
    return null;
  }
}
