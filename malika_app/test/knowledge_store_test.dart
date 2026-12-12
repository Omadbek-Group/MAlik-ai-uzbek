import 'package:flutter_test/flutter_test.dart';

import 'support/knowledge.dart';

void main() {
  test("qo'shilgan yozuv topiladi (so'z boshi bo'yicha)", () async {
    final k = await openTestStore();
    await k.add(source: 'online', title: 'Poytaxt', body: "Toshkent O'zbekiston poytaxti");

    final hits = await k.search('poytaxt');
    expect(hits, isNotEmpty);
    expect(hits.first.title, 'Poytaxt');
    expect(hits.first.source, 'online');
  });

  test('apostrof farqi qidiruvga xalaqit bermaydi', () async {
    final k = await openTestStore();
    await k.add(source: 'saved', title: 'Til', body: 'o‘zbek tili davlat tili');

    expect(await k.search("o'zbek"), isNotEmpty);
    expect(await k.search('o`zbek'), isNotEmpty);
  });

  test("prune eng eskisini o'chiradi", () async {
    final k = await openTestStore(maxBytes: 60);
    await k.add(source: 'online', title: 'birinchi', body: 'olma ' * 5);
    await k.add(source: 'online', title: 'ikkinchi', body: 'nok ' * 5);
    await k.add(source: 'online', title: 'uchinchi', body: 'uzum ' * 5);

    expect(await k.search('olma'), isEmpty);
    expect(await k.search('uzum'), isNotEmpty);
  });

  test("ko'proq so'z mos kelgan yozuv birinchi chiqadi", () async {
    final k = await openTestStore();
    await k.add(source: 'online', title: 'kam', body: 'olma bor');
    await k.add(source: 'online', title: "ko'p", body: 'olma olma va nok');
    await k.add(source: 'online', title: 'yoq', body: 'uzum');

    final hits = await k.search('olma nok');
    expect(hits.map((h) => h.title), ["ko'p", 'kam']);
  });

  test("maxsus belgilar qidiruvni buzmaydi", () async {
    final k = await openTestStore();
    await k.add(source: 'online', title: 'x', body: 'salom dunyo');

    expect(await k.search('"salom" AND (dunyo* OR'), isNotEmpty);
    expect(await k.search('???'), isEmpty);
  });
}
