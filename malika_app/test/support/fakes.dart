import 'package:malika_app/brain/connectivity.dart';
import 'package:malika_app/brain/llm_provider.dart';

class FakeProvider implements LlmProvider {
  FakeProvider(this.id, {this.ready = true, this.chunks = const [], this.failAfter});

  @override
  final String id;
  bool ready;
  List<String> chunks;

  /// Shuncha bo'lakdan keyin `LlmException('network')` tashlaydi.
  int? failAfter;
  int calls = 0;

  /// Berilsa, birinchi bo'lakdan oldin shu xato tashlanadi.
  Object? error;
  LlmRequest? lastRequest;

  @override
  Future<bool> isReady() async => ready;

  @override
  Stream<String> generate(LlmRequest r) async* {
    calls++;
    lastRequest = r;
    if (error != null) throw error!;
    for (var i = 0; i < chunks.length; i++) {
      if (failAfter != null && i >= failAfter!) {
        throw LlmException('network', 'aloqa uzildi');
      }
      yield chunks[i];
    }
    if (failAfter != null && failAfter! >= chunks.length) {
      throw LlmException('network', 'aloqa uzildi');
    }
  }
}

class FakeConnectivity implements Connectivity {
  FakeConnectivity({this.online = true, this.wifi = true});
  bool online;
  bool wifi;

  @override
  Future<bool> isOnline() async => online;

  @override
  Future<bool> isWifi() async => online && wifi;
}
