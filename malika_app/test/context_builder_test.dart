import 'package:flutter_test/flutter_test.dart';
import 'package:malika_app/knowledge/context_builder.dart';
import 'package:malika_app/knowledge/knowledge_store.dart';

void main() {
  test("hit'lar bo'sh bo'lsa prompt o'zgarmaydi", () {
    expect(buildSystemPrompt('Sen Malikasan', const []), 'Sen Malikasan');
  });

  test("har bir hit sarlavhasi va matni promptga qo'shiladi", () {
    final p = buildSystemPrompt('Sen Malikasan', const [
      KnowledgeHit(title: 'Poytaxt', snippet: 'Toshkent', source: 'online'),
      KnowledgeHit(title: 'Ob-havo', snippet: 'Quyoshli', source: 'topic'),
    ]);

    expect(p, startsWith('Sen Malikasan'));
    expect(p, contains('Poytaxt'));
    expect(p, contains('Toshkent'));
    expect(p, contains('Ob-havo'));
  });
}
