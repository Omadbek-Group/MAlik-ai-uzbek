import 'knowledge_store.dart';

/// Zaxiradan topilgan ma'lumotlarni internetsiz model uchun tizim promptiga qo'shadi.
String buildSystemPrompt(String base, List<KnowledgeHit> hits) {
  if (hits.isEmpty) return base;
  final b = StringBuffer(base)
    ..writeln()
    ..writeln()
    ..writeln("Telefondagi zaxiradan topilgan ma'lumotlar (javobda foydalan):");
  for (final h in hits) {
    b.writeln('- ${h.title}: ${h.snippet}');
  }
  return b.toString().trimRight();
}
