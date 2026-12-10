import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:malika_app/brain/sse.dart';

Stream<List<int>> _chunks(List<List<int>> parts) => Stream.fromIterable(parts);

void main() {
  test("bitta bo'lakda ikki hodisa", () async {
    final raw = utf8.encode('event: a\ndata: {"x":1}\n\nevent: b\ndata: {"x":2}\n\n');
    final events = await parseSse(_chunks([raw])).toList();

    expect(events.map((e) => e.event), ['a', 'b']);
    expect(events.map((e) => e.data), ['{"x":1}', '{"x":2}']);
  });

  test("bitta hodisa ikki bo'lakka (harf o'rtasidan) bo'lingan", () async {
    final raw = utf8.encode('event: a\r\ndata: o‘zbek\r\n\r\n');
    final cut = raw.indexOf(0x80); // ‘ belgisining o'rtasi
    final events = await parseSse(_chunks([raw.sublist(0, cut), raw.sublist(cut)])).toList();

    expect(events, hasLength(1));
    expect(events.single.data, 'o‘zbek');
  });

  test("event qatori bo'lmasa nomi bo'sh, oxirgi bo'sh qatorsiz hodisa ham chiqadi", () async {
    final events = await parseSse(_chunks([utf8.encode('data: salom')])).toList();

    expect(events.single.event, '');
    expect(events.single.data, 'salom');
  });
}
