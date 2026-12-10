import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:malika_app/actions/action_executor.dart';
import 'package:malika_app/actions/phone_action.dart';
import 'package:malika_app/app/malika_app.dart';
import 'package:malika_app/brain/brain_router.dart';
import 'package:malika_app/chat/chat_controller.dart';
import 'package:malika_app/settings/settings_store.dart';

import 'package:malika_app/voice/speech_input.dart';
import 'package:malika_app/voice/voice_controller.dart';

import 'support/fakes.dart';
import 'support/voice_fakes.dart';
import 'support/memory_secret_store.dart';

class _NoopExecutor implements ActionExecutor {
  @override
  Future<ActionResult> run(PhoneAction a) async => const ActionResult(true, 'ok');
}

void main() {
  testWidgets('ilova chat ekranini ochadi va xabar yuboradi', (tester) async {
    final settings = SettingsStore(MemorySecretStore());
    final controller = ChatController(
      router: BrainRouter(
        offline: FakeProvider('offline', chunks: ['Salom, Ustoz!']),
        online: const {},
        settings: settings,
        net: FakeConnectivity(online: false),
      ),
      confirm: (_) async => false,
      executor: _NoopExecutor(),
    );

    await tester.pumpWidget(ProviderScope(
      overrides: [
        chatControllerProvider.overrideWithValue(controller),
        settingsStoreProvider.overrideWithValue(settings),
      ],
      child: const MalikaApp(),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Malika'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('chat_input')), 'Salom');
    await tester.tap(find.byKey(const Key('send_button')));
    await tester.pumpAndSettle();

    expect(find.text('Salom'), findsOneWidget);
    expect(find.text('Salom, Ustoz!'), findsOneWidget);
  });

  testWidgets("mikrofon: aytilgan gap chatga yuboriladi", (tester) async {
    final settings = SettingsStore(MemorySecretStore());
    final input = FakeInput();
    final controller = ChatController(
      router: BrainRouter(
        offline: FakeProvider('offline', chunks: ['Eshitdim']),
        online: const {},
        settings: settings,
        net: FakeConnectivity(online: false),
      ),
      confirm: (_) async => false,
      executor: _NoopExecutor(),
    );

    await tester.pumpWidget(ProviderScope(
      overrides: [
        chatControllerProvider.overrideWithValue(controller),
        settingsStoreProvider.overrideWithValue(settings),
        voiceControllerProvider.overrideWithValue(VoiceController(input, FakeOutput([]))),
      ],
      child: const MalikaApp(),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('mic_button')));
    await tester.pumpAndSettle();
    expect(input.calls, contains('listen'));

    input.controller.add(const Transcript('salom malika', isFinal: true));
    await tester.pumpAndSettle();

    expect(find.text('salom malika'), findsOneWidget);
    expect(find.text('Eshitdim'), findsOneWidget);
  });

  testWidgets("AI javobi yonida Saqla tugmasi bor va bosilganda saqlaydi", (tester) async {
    final settings = SettingsStore(MemorySecretStore());
    final saved = <String>[];
    final controller = ChatController(
      router: BrainRouter(
        offline: FakeProvider('offline', chunks: ['Foydali javob']),
        online: const {},
        settings: settings,
        net: FakeConnectivity(online: false),
      ),
      confirm: (_) async => false,
      executor: _NoopExecutor(),
      saveToKnowledge: (t, b) async => saved.add(b),
    );
    await tester.pumpWidget(ProviderScope(
      overrides: [
        chatControllerProvider.overrideWithValue(controller),
        settingsStoreProvider.overrideWithValue(settings),
      ],
      child: const MalikaApp(),
    ));
    await tester.enterText(find.byKey(const Key('chat_input')), 'Savol');
    await tester.tap(find.byKey(const Key('send_button')));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Saqla'));
    await tester.pumpAndSettle();

    expect(saved, ['Foydali javob']);
  });
}
