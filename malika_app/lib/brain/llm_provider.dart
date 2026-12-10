import 'dart:typed_data';

import '../chat/chat_message.dart';

class LlmRequest {
  const LlmRequest({required this.history, required this.system, this.imageJpeg});

  /// Oxirgi element — foydalanuvchining joriy xabari.
  final List<ChatMessage> history;
  final String system;
  final Uint8List? imageJpeg;
}

class LlmException implements Exception {
  LlmException(this.code, [this.message = '']);

  /// Masalan: `auth`, `rate`, `network`, `offline`, `no_vision`.
  final String code;
  final String message;

  @override
  String toString() => 'LlmException($code): $message';
}

abstract class LlmProvider {
  String get id;

  Future<bool> isReady();

  /// Javob matnini bo'laklab qaytaradi; xatoda [LlmException] tashlaydi.
  Stream<String> generate(LlmRequest r);
}
