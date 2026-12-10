import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:malika_app/actions/action_executor.dart';
import 'package:malika_app/actions/action_log.dart';
import 'package:malika_app/actions/phone_action.dart';
import 'package:malika_app/brain/brain_router.dart';
import 'package:malika_app/brain/llm_provider.dart';
import 'package:malika_app/chat/chat_controller.dart';
import 'package:malika_app/chat/chat_message.dart';
import 'package:malika_app/settings/settings_store.dart';

import 'support/fakes.dart';
import 'support/knowledge.dart';
import 'support/memory_secret_store.dart';

class FakeExecutor implements ActionExecutor {
  final runs = <PhoneAction>[];
  @override
  Future<ActionResult> run(PhoneAction a) async {
    runs.add(a);
    return const ActionResult(true, 'Bajarildi');
  }
}

void main() {
  late FakeProvider offline;
  late FakeExecutor executor;
  late ActionLog log;
  late List<PhoneAction> asked;

  ChatController controller({required bool allow}) => ChatController(
        router: BrainRouter(
          offline: offline,
          online: const {},
          settings: SettingsStore(MemorySecretStore()),
          net: FakeConnectivity(online: false),
        ),
        confirm: (a) async {
          asked.add(a);
          return allow;
        },
        executor: executor,
        log: log,
      );

  setUp(() async {
    offline = FakeProvider('offline');
    executor = FakeExecutor();
    log = await ActionLog.open((await openTestStore()).database);
    asked = [];
  });

  test("oddiy javob chatga qo'shiladi", () async {
    offline.chunks = ['Salom, ', 'Ustoz!'];
    final c = controller(allow: true);

    await c.send('Salom');

    expect(c.messages.map((m) => m.role), [Role.user, Role.ai]);
    expect(c.messages.last.text, 'Salom, Ustoz!');
    expect(asked, isEmpty);
  });

  test("tizim promptida amallar formati bor", () async {
    offline.chunks = ['ok'];
    await controller(allow: true).send('Salom');

    expect(offline.lastRequest!.system, contains('```action'));
  });

  test("ruxsat berilmasa amal bajarilmaydi va jurnalga yoziladi", () async {
    offline.chunks = ['Xo\'p.\n```action\n{"type":"dial","target":"Onam"}\n```'];
    final c = controller(allow: false);

    await c.send("Onamga qo'ng'iroq qil");

    expect(asked.single, isA<Dial>());
    expect(executor.runs, isEmpty);
    expect(c.messages[1].text, "Xo'p.");
    final rows = await log.recent(5);
    expect(rows.single.allowed, isFalse);
  });

  test("ruxsat berilsa amal bajariladi va natija chatga yoziladi", () async {
    offline.chunks = ['```action\n{"type":"torch","on":true}\n```'];
    final c = controller(allow: true);

    await c.send('Chiroqni yoq');

    expect(executor.runs.single, isA<Torch>());
    expect(c.messages.last.role, Role.system);
    expect(c.messages.last.text, 'Bajarildi');
    expect((await log.recent(5)).single.allowed, isTrue);
  });

  test("hech qaysi AI tayyor bo'lmasa model yuklash maslahati chiqadi", () async {
    offline.ready = false;
    final c = controller(allow: true);

    await c.send('Salom');

    expect(c.messages.last.role, Role.system);
    expect(c.messages.last.text, contains('modelni yuklab oling'));
  });

  test("javob tugagach speak chaqiriladi (amal bloki siz)", () async {
    offline.chunks = ['Chiroq yoqiladi.\n```action\n{"type":"torch","on":true}\n```'];
    final spoken = <String>[];
    final c = ChatController(
      router: BrainRouter(
        offline: offline,
        online: const {},
        settings: SettingsStore(MemorySecretStore()),
        net: FakeConnectivity(online: false),
      ),
      confirm: (_) async => false,
      executor: executor,
      speak: (t) async => spoken.add(t),
    );

    await c.send('Chiroqni yoq');

    expect(spoken, ['Chiroq yoqiladi.']);
  });

  test("tashqi eslatma (kompyuter javobi) chatga tizim xabari sifatida qo'shiladi", () async {
    final c = controller(allow: true);
    c.addNote('Telegram ochildi');
    expect(c.messages.single.role, Role.system);
    expect(c.messages.single.text, 'Kompyuter: Telegram ochildi');
  });

  group('rasm va saqlash', () {
    ChatController make({
      Future<Uint8List> Function(String)? draw,
      Future<void> Function(String, String)? save,
    }) =>
        ChatController(
          router: BrainRouter(
            offline: offline,
            online: const {},
            settings: SettingsStore(MemorySecretStore()),
            net: FakeConnectivity(online: false),
          ),
          confirm: (_) async => false,
          executor: executor,
          drawImage: draw,
          saveToKnowledge: save,
        );

    test("'rasm chiz' so'rovi rasm yaratuvchiga ketadi, AI'ga emas", () async {
      String? prompt;
      final c = make(draw: (p) async {
        prompt = p;
        return Uint8List.fromList([7, 7]);
      });

      await c.send("Rasm chiz: tog'lar");

      expect(prompt, "tog'lar");
      expect(offline.calls, 0);
      expect(c.messages.last.role, Role.ai);
      expect(c.messages.last.image, [7, 7]);
    });

    test("rasm yaratuvchi xato bersa tizim xabari chiqadi", () async {
      final c = make(draw: (_) async => throw LlmException('offline', 'Rasm chizish uchun internet kerak'));
      await c.send('rasm chiz mushuk');
      expect(c.messages.last.role, Role.system);
      expect(c.messages.last.text, contains('internet kerak'));
    });

    test("Saqla: AI javobi savol sarlavhasi bilan zaxiraga yoziladi", () async {
      offline.chunks = ['Javob matni'];
      final saved = <(String, String)>[];
      final c = make(save: (t, b) async => saved.add((t, b)));
      await c.send('Savol nima?');

      await c.save(c.messages.last);

      expect(saved, [('Savol nima?', 'Javob matni')]);
      expect(c.messages.last.text, contains('saqlandi'));
    });
  });
}
