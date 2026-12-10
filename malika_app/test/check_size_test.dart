import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/check_size.dart';

void main() {
  test("chegaradan kichik fayl OK", () {
    final r = checkSize(40 * 1024 * 1024, 60);
    expect(r.ok, isTrue);
    expect(r.message, 'OK: 40 MB <= 60 MB');
  });

  test("chegaradan katta fayl rad etiladi", () {
    final r = checkSize(61 * 1024 * 1024, 60);
    expect(r.ok, isFalse);
    expect(r.message, 'KATTA: 61 MB > 60 MB');
  });

  test("skript: yo'q fayl uchun 2, katta fayl uchun 1 bilan chiqadi", () async {
    final dir = await Directory.systemTemp.createTemp('size');
    final f = File('${dir.path}/a.aab')..writeAsBytesSync(List.filled(2 * 1024 * 1024, 0));
    final missing = await Process.run('dart', ['run', 'tool/check_size.dart', '${dir.path}/x.aab', '60'], runInShell: true);
    final big = await Process.run('dart', ['run', 'tool/check_size.dart', f.path, '1'], runInShell: true);
    final fine = await Process.run('dart', ['run', 'tool/check_size.dart', f.path, '60'], runInShell: true);
    await dir.delete(recursive: true);
    expect(missing.exitCode, 2);
    expect(big.exitCode, 1);
    expect(fine.exitCode, 0);
    expect(fine.stdout.toString().trim(), 'OK: 2 MB <= 60 MB');
  }, timeout: const Timeout(Duration(minutes: 3)));
}
