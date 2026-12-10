import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:malika_app/actions/action_executor.dart';
import 'package:malika_app/actions/phone_action.dart';
import 'package:malika_app/app/malika_app.dart';
import 'package:malika_app/brain/brain_router.dart';
import 'package:malika_app/chat/chat_controller.dart';
import 'package:malika_app/settings/settings_store.dart';

import 'support/fakes.dart';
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
}
