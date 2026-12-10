import 'package:flutter_test/flutter_test.dart';
import 'package:malika_app/actions/action_parser.dart';
import 'package:malika_app/actions/phone_action.dart';

String _reply(String json) => 'Xo\'p, Ustoz.\n```action\n$json\n```';

void main() {
  test("to'g'ri dial bloki ajratiladi va matndan olib tashlanadi", () {
    final r = parseAiReply(_reply('{"type":"dial","target":"Onam"}'));

    expect(r.action, isA<Dial>());
    expect((r.action as Dial).target, 'Onam');
    expect(r.text, "Xo'p, Ustoz.");
  });

  test("buzilgan JSON -> amal yo'q, matn to'liq qoladi", () {
    final raw = _reply('{"type":"dial","target":');
    final r = parseAiReply(raw);

    expect(r.action, isNull);
    expect(r.text, raw);
  });

  test("noma'lum type -> amal yo'q", () {
    expect(parseAiReply(_reply('{"type":"format_disk"}')).action, isNull);
  });

  test("majburiy maydon yo'q yoki noto'g'ri -> amal yo'q", () {
    expect(parseAiReply(_reply('{"type":"dial"}')).action, isNull);
    expect(parseAiReply(_reply('{"type":"alarm","hour":25,"minute":0}')).action, isNull);
    expect(parseAiReply(_reply('{"type":"volume","percent":"baland"}')).action, isNull);
  });

  test("blok umuman yo'q -> amal yo'q", () {
    final r = parseAiReply('Salom, Ustoz!');
    expect(r.action, isNull);
    expect(r.text, 'Salom, Ustoz!');
  });

  test('barcha turlar ajratiladi', () {
    expect(parseAiReply(_reply('{"type":"open_app","name":"Telegram"}')).action, isA<OpenApp>());
    expect(parseAiReply(_reply('{"type":"sms","target":"+998901234567","body":"Salom"}')).action, isA<ComposeSms>());
    expect(parseAiReply(_reply('{"type":"alarm","hour":7,"minute":30}')).action, isA<SetAlarm>());
    expect(parseAiReply(_reply('{"type":"open_url","url":"https://kun.uz"}')).action, isA<OpenUrl>());
    expect(parseAiReply(_reply('{"type":"torch","on":true}')).action, isA<Torch>());
    expect(parseAiReply(_reply('{"type":"volume","percent":40}')).action, isA<Volume>());
    expect(parseAiReply(_reply('{"type":"pc","command":"Telegramni och"}')).action, isA<PcCommand>());
  });

  test("faqat http/https manzillar qabul qilinadi", () {
    expect(parseAiReply(_reply('{"type":"open_url","url":"file:///sdcard/x"}')).action, isNull);
  });

  test("describeUz o'zbekcha savol qaytaradi", () {
    expect(const Dial('Onam').describeUz(), "Onamga qo'ng'iroq qilaymi");
    expect(const Torch(true).describeUz(), 'Chiroqni yoqaymi');
    expect(const SetAlarm(7, 5, null).describeUz(), "Budilnikni 07:05 ga qo'yaymi");
  });
}
