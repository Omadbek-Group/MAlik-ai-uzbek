import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:malika_app/settings/settings_screen.dart';
import 'package:malika_app/settings/settings_store.dart';

import 'support/memory_secret_store.dart';

void main() {
  testWidgets('kalitlar, rejim va onlayn AI saqlanadi', (tester) async {
    final store = SettingsStore(MemorySecretStore());
    await tester.pumpWidget(MaterialApp(home: SettingsScreen(store: store, onOpenModels: () {})));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('claude_key')), 'sk-test');
    await tester.enterText(find.byKey(const Key('hf_token')), 'hf_x');
    await tester.tap(find.byKey(const Key('offline_only')));
    await tester.tap(find.text('Claude'));
    await tester.scrollUntilVisible(find.byKey(const Key('save_settings')), 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save_settings')));
    await tester.pumpAndSettle();

    expect(await store.claudeKey(), 'sk-test');
    expect(await store.hfToken(), 'hf_x');
    expect(await store.mode(), AiMode.offlineOnly);
    expect(await store.preferredOnline(), OnlineAi.claude);
  });

  testWidgets('kalitlar ochiq matn sifatida ko\'rsatilmaydi', (tester) async {
    final store = SettingsStore(MemorySecretStore());
    await store.setClaudeKey('sk-secret');
    await tester.pumpWidget(MaterialApp(home: SettingsScreen(store: store, onOpenModels: () {})));
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(find.byKey(const Key('claude_key')));
    expect(field.obscureText, isTrue);
  });

  testWidgets("kompyuterga ulanish bo'limi ochiladi", (tester) async {
    var opened = false;
    await tester.pumpWidget(MaterialApp(
      home: SettingsScreen(
        store: SettingsStore(MemorySecretStore()),
        onOpenModels: () {},
        onOpenPcLink: () => opened = true,
      ),
    ));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Kompyuterga ulanish'), 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kompyuterga ulanish'));
    expect(opened, isTrue);
  });
}
