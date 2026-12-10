import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:malika_app/brain/gemma_provider.dart';
import 'package:malika_app/brain/llm_provider.dart';
import 'package:malika_app/chat/chat_message.dart';

class FakeEngine implements GemmaEngine {
  String? loadedPath;
  bool? loadedVision;
  String? lastSystem;
  String? lastText;
  Uint8List? lastImage;

  @override
  Future<void> load(String path, {required bool vision}) async {
    loadedPath = path;
    loadedVision = vision;
  }

  @override
  Stream<String> reply({required String system, required String text, Uint8List? image}) {
    lastSystem = system;
    lastText = text;
    lastImage = image;
    return Stream.fromIterable(['Va', 'alaykum']);
  }
}

LlmRequest _req({Uint8List? image}) => LlmRequest(
      history: [ChatMessage(id: '1', role: Role.user, text: 'Salom')],
      system: 'Sen Malikasan',
      imageJpeg: image,
    );

void main() {
  test("model yo'q -> isReady false", () async {
    final p = GemmaProvider(FakeEngine(), (_) async => null);
    expect(await p.isReady(), isFalse);
    expect(p.id, 'offline');
  });

  test("gemma-3n bor bo'lsa u tanlanadi (rasm bilan)", () async {
    final engine = FakeEngine();
    final p = GemmaProvider(engine, (id) async => id == 'gemma-3n' ? File('3n.litertlm') : File('small.litertlm'));

    final out = await p.generate(_req(image: Uint8List(3))).toList();

    expect(out, ['Va', 'alaykum']);
    expect(engine.loadedPath, endsWith('3n.litertlm'));
    expect(engine.loadedVision, isTrue);
    expect(engine.lastImage, hasLength(3));
    expect(engine.lastText, 'Salom');
    expect(engine.lastSystem, 'Sen Malikasan');
  });

  test("faqat kichik model bo'lsa rasmli so'rov no_vision xatosini beradi", () async {
    final p = GemmaProvider(FakeEngine(), (id) async => id == 'gemma-small' ? File('small.litertlm') : null);

    expect(
      p.generate(_req(image: Uint8List(3))).toList(),
      throwsA(isA<LlmException>().having((e) => e.code, 'code', 'no_vision')),
    );
    expect(await p.generate(_req()).toList(), ['Va', 'alaykum']);
  });
}
