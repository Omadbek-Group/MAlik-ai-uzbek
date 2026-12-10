import 'dart:typed_data';

enum Role { user, ai, system }

class ChatMessage {
  ChatMessage({
    required this.id,
    required this.role,
    required this.text,
    DateTime? at,
    this.image,
  }) : at = at ?? DateTime.now();

  final String id;
  final Role role;
  String text;
  final DateTime at;

  /// AI chizgan rasm (bo'lsa).
  Uint8List? image;
}
