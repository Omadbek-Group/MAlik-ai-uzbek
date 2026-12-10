enum Role { user, ai, system }

class ChatMessage {
  ChatMessage({
    required this.id,
    required this.role,
    required this.text,
    DateTime? at,
  }) : at = at ?? DateTime.now();

  final String id;
  final Role role;
  String text;
  final DateTime at;
}
