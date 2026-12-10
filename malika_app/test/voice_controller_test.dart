import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:malika_app/voice/voice_controller.dart';

import 'support/voice_fakes.dart';

void main() {
  late FakeInput input;
  late FakeOutput output;
  late VoiceController voice;

  setUp(() {
    input = FakeInput();
    output = FakeOutput(input.calls);
    voice = VoiceController(input, output);
  });

  test("say matnni tozalab aytadi", () async {
    await voice.say('**Salom**');
    expect(output.spoken, ['Salom.']);
  });

  test("ovoz modeli yo'q bo'lsa jim qoladi va VoiceUnavailable chiqaradi", () async {
    output.ready = false;
    final events = <VoiceEvent>[];
    voice.events.listen(events.add);

    await voice.say('Salom');
    await Future<void>.delayed(Duration.zero);

    expect(output.spoken, isEmpty);
    expect(events.single, isA<VoiceUnavailable>());
  });

  test("tinglash boshlanganda avval gapirish to'xtatiladi", () async {
    await voice.startListening();
    expect(input.calls, ['stopOutput', 'listen']);
  });

  test("faqat yakuniy matnlar finalTranscripts'ga chiqadi", () async {
    final finals = <String>[];
    voice.finalTranscripts.listen(finals.add);
    await voice.startListening();

    input.controller
      ..add(const Transcript('sal', isFinal: false))
      ..add(const Transcript('salom malika', isFinal: true))
      ..add(const Transcript('  ', isFinal: true));
    await Future<void>.delayed(Duration.zero);

    expect(finals, ['salom malika']);
  });

  test("eshitish modeli yo'q bo'lsa tinglash boshlanmaydi", () async {
    input.ready = false;
    final events = <VoiceEvent>[];
    voice.events.listen(events.add);

    await voice.startListening();
    await Future<void>.delayed(Duration.zero);

    expect(input.calls, isNot(contains('listen')));
    expect(events.single, isA<VoiceUnavailable>());
  });

  test('PCM16 baytlari -1..1 oralig\'idagi float\'larga aylanadi', () {
    final bytes = Uint8List.fromList([0x00, 0x00, 0xFF, 0x7F, 0x00, 0x80]);
    final f = pcm16ToFloat32(bytes);
    expect(f[0], 0);
    expect(f[1], closeTo(1, 0.001));
    expect(f[2], -1);
  });
}
