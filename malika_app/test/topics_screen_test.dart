import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:malika_app/settings/settings_store.dart';
import 'package:malika_app/settings/topics_screen.dart';

import 'support/memory_secret_store.dart';

void main() {
  testWidgets("mavzu qo'shiladi va o'chiriladi", (tester) async {
    final store = SettingsStore(MemorySecretStore());
    await store.setTopics(['Ob-havo']);
    await tester.pumpWidget(MaterialApp(home: TopicsScreen(store: store)));
    await tester.pumpAndSettle();
    expect(find.text('Ob-havo'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('topic_input')), 'Futbol');
    await tester.tap(find.byKey(const Key('topic_add')));
    await tester.pumpAndSettle();
    expect(await store.topics(), ['Ob-havo', 'Futbol']);

    await tester.tap(find.byKey(const Key('topic_delete_Ob-havo')));
    await tester.pumpAndSettle();
    expect(await store.topics(), ['Futbol']);
    expect(find.text('Ob-havo'), findsNothing);
  });
}
