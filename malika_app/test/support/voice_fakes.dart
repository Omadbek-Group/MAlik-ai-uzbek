import 'dart:async';

import 'package:malika_app/voice/speech_input.dart';
import 'package:malika_app/voice/speech_output.dart';

class FakeInput implements SpeechInput {
  bool ready = true;
  final calls = <String>[];
  final controller = StreamController<Transcript>();

  @override
  Future<bool> isReady() async => ready;
  @override
  Stream<Transcript> listen() {
    calls.add('listen');
    return controller.stream;
  }

  @override
  Future<void> stop() async => calls.add('stopInput');
}

class FakeOutput implements SpeechOutput {
  FakeOutput(this.log);
  final List<String> log;
  bool ready = true;
  final spoken = <String>[];

  @override
  Future<bool> isReady() async => ready;
  @override
  Future<void> speak(String text) async => spoken.add(text);
  @override
  Future<void> stop() async => log.add('stopOutput');
}

