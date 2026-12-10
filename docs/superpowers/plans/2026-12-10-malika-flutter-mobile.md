# Malika Flutter telefon ilovasi — amalga oshirish rejasi

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `malika_app/` dagi Flutter shablonini internetsiz va onlayn ishlaydigan, o'zbekcha gapiradigan, ruxsat so'rab telefon amallarini bajaradigan Malika ilovasiga aylantirish.

**Architecture:** Barcha AI'lar bitta `LlmProvider` interfeysi orqali ishlaydi. Qaysi provayder javob berishini `BrainRouter` tanlaydi: internetsiz Gemma, Gemini yoki Claude. AI telefon amalini `PhoneAction` JSON ko'rinishida qaytaradi. `PermissionGate` foydalanuvchidan ruxsat so'raydi, `ActionExecutor` amalni bajaradi. Modellar o'rnatilgandan keyin `ModelManager` orqali yuklab olinadi. Ma'lumot zaxirasi SQLite FTS5 bazasida saqlanadi.

**Tech Stack:** Flutter 3.x / Dart 3, `flutter_riverpod`, `http`, `flutter_secure_storage`, `connectivity_plus`, `sqflite` (+ `sqflite_common_ffi` testlar uchun), `flutter_gemma`, `vosk_flutter`, `sherpa_onnx`, `android_intent_plus`, `url_launcher`, `torch_light`, `socket_io_client`, `mobile_scanner`, `crypto`, `path_provider`, `mocktail`.

**Spec:** `docs/superpowers/specs/2026-12-10-malika-flutter-mobile-design.md`

## Global Constraints

- Ilova paketi (`flutter build appbundle --release`) **60 MB dan oshmasligi** kerak. Modellar APK ichiga qo'shilmaydi.
- Modellar standart holatda **faqat Wi‑Fi** orqali yuklanadi, uzilsa davom etadi va **SHA‑256** bilan tekshiriladi.
- Ma'lumot zaxirasi standart chegarasi **200 MB**. Chegaradan oshsa, eng eski yozuvlar o'chiriladi.
- **Hech bir telefon amali ruxsatsiz bajarilmaydi.** SMS va qo'ng'iroq faqat tizim oynasini ochadi, "Yuborish"ni foydalanuvchi bosadi. `SEND_SMS`, `CALL_PHONE`, `READ_SMS`, `READ_CALL_LOG` ruxsatlari Manifest'ga **qo'shilmaydi**.
- API kalitlari faqat `flutter_secure_storage` da saqlanadi, loglarga yozilmaydi.
- Claude: `POST https://api.anthropic.com/v1/messages`, sarlavhalar `x-api-key`, `anthropic-version: 2026-10-21`, `anthropic-beta: server-side-fallback-2026-07-01`. So'rov parametrlari: `model: "claude-opus-5-5"`, `stream: true`, `max_tokens: 64000`, `fallbacks: "default"`, `output_config: {effort: "low"}`. `stop_reason == "refusal"` alohida xabar sifatida ko'rsatiladi.
- Ilova matnlari o'zbek tilida (lotin), murojaat — "Ustoz".
- Telefon amallari faqat Android'da. iOS'da `ActionExecutor` "bu telefonda mavjud emas" deb javob qaytaradi.

## Review Focus

1. **Javob o'rtasida internet uzilishi** — oqim xato bilan tugasa, chatda yarim javob qoladi va avtomatik ravishda internetsiz modelga o'tiladi (Task 3, Task 4 testlari).
2. **AI noto'g'ri yoki chala JSON amal qaytarsa** — amal bajarilmaydi, matn oddiy javob sifatida ko'rsatiladi (Task 7 testi).
3. **Yuklab olish uzilib, ilova qayta ochilsa** — qolgan joyidan davom etadi. Buzilgan fayl SHA‑256 tekshiruvidan o'tmay o'chiriladi (Task 5 testi).
4. **O'zbekcha apostroflar** (`o‘`, `o'`, `` o` ``) — zaxira qidiruvida va TTS tozalashda bir xil ishlanadi (Task 2, Task 6 testlari).
5. **Ruxsat oynasi javobsiz yopilsa** (orqaga tugmasi) — "Yo'q" deb hisoblanadi va jurnalga yoziladi (Task 7 testi).

---

### Task 0: Asboblarni o'rnatish (Ustoz bajaradi)

- [ ] **Step 1:** Flutter SDK (stable) va Android Studio o'rnating, keyin Android SDK va bitta emulyator yoki USB orqali telefon ulang.
- [ ] **Step 2:** Tekshiring: `flutter doctor`. Kutilgan natija: `Flutter` va `Android toolchain` qatorlarida `[✓]`.
- [ ] **Step 3:** Tekshiring: `cd malika_app && flutter test`. Kutilgan natija: shablon testi PASS.

### Task 1: Ilova asosi, sozlamalar va chat ekrani

**Files:**
- Modify: `malika_app/pubspec.yaml`, `malika_app/lib/main.dart`, `malika_app/android/app/src/main/AndroidManifest.xml`
- Create: `malika_app/lib/app/malika_app.dart`, `malika_app/lib/settings/settings_store.dart`, `malika_app/lib/chat/chat_screen.dart`, `malika_app/lib/chat/chat_message.dart`
- Test: `malika_app/test/app_test.dart`, `malika_app/test/settings_store_test.dart`

**Interfaces:**
- Produces: `class ChatMessage { final String id; final Role role; String text; final DateTime at; }` bu yerda `enum Role { user, ai, system }`.
- Produces: `abstract class SecretStore { Future<String?> read(String k); Future<void> write(String k, String? v); }` va `class SettingsStore { SettingsStore(SecretStore s); Future<String?> geminiKey(); Future<String?> claudeKey(); Future<void> setGeminiKey(String?); Future<void> setClaudeKey(String?); Future<AiMode> mode(); Future<void> setMode(AiMode); OnlineAi preferredOnline; }`, bu yerda `enum AiMode { auto, offlineOnly }` va `enum OnlineAi { gemini, claude }`.

- [ ] **Step 1: Failing testlarni yozing.**
  - `app_test.dart`: `testWidgets('ilova chat ekranini ochadi')` — `find.text('Malika')` va `find.byKey(Key('chat_input'))` topiladi.
  - `settings_store_test.dart`: `test('kalit saqlanadi va o\'chiriladi')` — `setClaudeKey('k')` dan keyin `claudeKey() == 'k'`, `setClaudeKey(null)` dan keyin `null`. `test('standart rejim auto')` — `mode() == AiMode.auto`. Xotiradagi soxta `SecretStore` ishlatiladi.
- [ ] **Step 2:** Ishga tushiring: `flutter test test/app_test.dart test/settings_store_test.dart`. Kutilgan natija: FAIL.
- [ ] **Step 3:** Bog'liqliklarni qo'shing. Shablonni olib tashlang, qorong'i mavzu va `ProviderScope` bilan `MalikaApp` yozing. Chat ekrani `ListView`, kiritish maydoni (`Key('chat_input')`) va mikrofon tugmasidan iborat. Manifest'ga faqat `INTERNET`, `RECORD_AUDIO`, `CAMERA`, `FLASHLIGHT` va `ACCESS_NETWORK_STATE` ruxsatlarini qo'shing.
- [ ] **Step 4:** Ishga tushiring: `flutter test`. Kutilgan natija: PASS.
- [ ] **Step 5: Commit:** `feat(mobile): Malika ilova asosi va sozlamalar`

### Task 2: O'zbekcha matn tozalagich (TTS uchun)

**Files:**
- Create: `malika_app/lib/voice/text_cleaner.dart`
- Test: `malika_app/test/text_cleaner_test.dart`

**Interfaces:**
- Produces: `String cleanForTts(String text)` va `String normalizeApostrophes(String text)`.

Mantiq `main.py` dagi `_premium_tts_preclean` bilan bir xil bo'ladi: HTML, Markdown va kod bloklarini olib tashlaydi, apostroflarni birxillashtiradi, URL'dagi `.` ni ` nuqta ` ga almashtiradi, takroriy tinish belgilarini qisqartiradi, emojilarni olib tashlaydi, oxiriga nuqta qo'yadi.

- [ ] **Step 1: Failing testlar.**
  - `normalizeApostrophes('o‘g‘il O`zbek')` natijasi `"o'g'il O'zbek"`.
  - `cleanForTts('**Salom**!!! 😀')` natijasi `'Salom!'`.
  - `cleanForTts('```x=1``` tayyor')` natijasi `'tayyor.'`.
  - `cleanForTts('sayt: https://a.uz')` natijasida `'a nuqta uz'` bor.
  - `cleanForTts('')` natijasi `''`.
- [ ] **Step 2:** `flutter test test/text_cleaner_test.dart` → FAIL.
- [ ] **Step 3:** Ikkala funksiyani yozing.
- [ ] **Step 4:** Testni qayta ishga tushiring → PASS.
- [ ] **Step 5: Commit:** `feat(mobile): o'zbekcha TTS matn tozalagich`

### Task 3: AI interfeysi va tanlovchi (`BrainRouter`)

**Files:**
- Create: `malika_app/lib/brain/llm_provider.dart`, `malika_app/lib/brain/brain_router.dart`, `malika_app/lib/brain/connectivity.dart`
- Test: `malika_app/test/brain_router_test.dart`

**Interfaces:**
- Consumes: `SettingsStore`, `AiMode`, `OnlineAi` (Task 1).
- Produces:
  - `class LlmRequest { final List<ChatMessage> history; final String system; final Uint8List? imageJpeg; }`
  - `abstract class LlmProvider { String get id; Future<bool> isReady(); Stream<String> generate(LlmRequest r); }` — oqim matn bo'laklarini qaytaradi, xato bo'lsa `LlmException(code, message)` tashlaydi.
  - `abstract class Connectivity { Future<bool> isOnline(); Future<bool> isWifi(); }`
  - `class BrainRouter { BrainRouter({required LlmProvider offline, required Map<OnlineAi, LlmProvider> online, required SettingsStore settings, required Connectivity net}); Stream<BrainEvent> ask(LlmRequest r); }`
  - `sealed class BrainEvent`: `TextChunk(String)`, `SwitchedToOffline(String reason)`, `Refused(String? category)`, `NoProviderAvailable()`.

Tanlash qoidasi: `offlineOnly` rejimida → offline. Internet bor, tanlangan onlayn AI'ning kaliti bor va `isReady` → onlayn. Aks holda → offline. Onlayn oqim `LlmException` bilan tugasa → `SwitchedToOffline` chiqariladi va so'rov offline provayderga qayta beriladi. Offline ham tayyor bo'lmasa → `NoProviderAvailable`.

- [ ] **Step 1: Failing testlar** (soxta provayderlar bilan):
  - `'internet va kalit bor -> claude'` — natija `TextChunk` va claude soxtasi chaqirilgan.
  - `'internet yo\'q -> offline'`.
  - `'offlineOnly rejimi internet bo\'lsa ham offline'`.
  - `'onlayn oqim o\'rtada uzilsa offline davom etadi'` — hodisalar ketma-ketligi `[TextChunk('Sal'), SwitchedToOffline(_), TextChunk(...)]`.
  - `'hech biri tayyor emas -> NoProviderAvailable'`.
- [ ] **Step 2:** `flutter test test/brain_router_test.dart` → FAIL.
- [ ] **Step 3:** Interfeyslarni va `BrainRouter` ni yozing. `Connectivity` ning haqiqiy versiyasi `connectivity_plus` orqali ishlaydi.
- [ ] **Step 4:** Testni qayta ishga tushiring → PASS.
- [ ] **Step 5: Commit:** `feat(mobile): AI tanlovchi BrainRouter`

### Task 4: Onlayn provayderlar — Claude va Gemini

**Files:**
- Create: `malika_app/lib/brain/sse.dart`, `malika_app/lib/brain/claude_provider.dart`, `malika_app/lib/brain/gemini_provider.dart`
- Test: `malika_app/test/claude_provider_test.dart`, `malika_app/test/gemini_provider_test.dart`, `malika_app/test/sse_test.dart`

**Interfaces:**
- Consumes: `LlmProvider`, `LlmRequest`, `LlmException` (Task 3), `SettingsStore` (Task 1).
- Produces:
  - `Stream<SseEvent> parseSse(Stream<List<int>> bytes)`, bu yerda `class SseEvent { String event; String data; }`.
  - `class ClaudeProvider implements LlmProvider { ClaudeProvider(http.Client c, SettingsStore s); }` (`id == 'claude'`).
  - `class GeminiProvider implements LlmProvider { GeminiProvider(http.Client c, SettingsStore s); }` (`id == 'gemini'`).
  - `class RefusalException extends LlmException`.

Claude: so'rov tanasi va sarlavhalar Global Constraints'da berilgan. Rasm bo'lsa, `{"type":"image","source":{"type":"base64","media_type":"image/jpeg","data":...}}` matndan oldin qo'yiladi. Faqat `content_block_delta` hodisasidagi `delta.type == "text_delta"` matni chiqariladi. `message_delta` da `stop_reason == "refusal"` kelsa → `RefusalException`. HTTP 401 → `LlmException('auth')`, 429 → `LlmException('rate')`.
Gemini: `POST https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:streamGenerateContent?alt=sse`, sarlavha `x-goog-api-key`. Matn `candidates[0].content.parts[*].text` dan olinadi.

- [ ] **Step 1: Failing testlar.**
  - `sse_test`: ikki hodisa bitta TCP bo'lagiga yopishib kelsa ham, yoki bitta hodisa ikki bo'lakka bo'linib kelsa ham to'g'ri 2 ta `SseEvent` chiqadi.
  - `claude_provider_test` (`MockClient` bilan): so'rovda `model == 'claude-opus-5-5'`, `fallbacks == 'default'`, `stream == true`, sarlavhada `anthropic-version: 2026-10-21` bor. Ikki `text_delta` → `['Sal','om']`. `refusal` → `RefusalException`. 401 → `LlmException` (`code == 'auth'`). Kalit yo'q → `isReady() == false`.
  - `gemini_provider_test`: ikki SSE bo'lak → matnlar ketma-ket chiqadi. 403 → `LlmException('auth')`.
- [ ] **Step 2:** `flutter test test/sse_test.dart test/claude_provider_test.dart test/gemini_provider_test.dart` → FAIL.
- [ ] **Step 3:** `parseSse`, `ClaudeProvider` va `GeminiProvider` ni yozing. `BrainRouter` dagi `Refused` hodisasi `RefusalException` dan kelib chiqadi; bu holatda offline modelga **o'tilmaydi**.
- [ ] **Step 4:** Testlarni qayta ishga tushiring → PASS.
- [ ] **Step 5: Commit:** `feat(mobile): Claude va Gemini onlayn provayderlari`

### Task 5: Model yuklab olish menejeri

**Files:**
- Create: `malika_app/lib/models/model_catalog.dart`, `malika_app/lib/models/model_manager.dart`, `malika_app/lib/models/models_screen.dart`
- Test: `malika_app/test/model_manager_test.dart`

**Interfaces:**
- Consumes: `Connectivity` (Task 3).
- Produces:
  - `class ModelSpec { final String id, title, purpose, url, sha256; final int bytes; final ModelKind kind; }`, bu yerda `enum ModelKind { llm, llmVision, stt, tts }`.
  - `const List<ModelSpec> modelCatalog` — 4 ta yozuv: `gemma-small` (llm), `gemma-3n` (llmVision), `vosk-uz` (stt), `mms-uz` (tts). Aniq URL va SHA‑256 qiymatlarini quruvchi model sahifalaridan oladi.
  - `class ModelManager { ModelManager(http.Client c, Directory dir, Connectivity net); Stream<DownloadProgress> download(ModelSpec m, {bool allowMobileData = false}); Future<File?> fileFor(String id); Future<void> delete(String id); }`
  - `DownloadProgress { int received, total; DownloadState state; }`, bu yerda `enum DownloadState { running, done, failedChecksum, blockedNoWifi, failed }`.

Davom ettirish: qisman yuklangan fayl `<id>.part` nomi bilan saqlanadi. Keyingi urinishda `Range: bytes=<uzunlik>-` sarlavhasi yuboriladi. Tugagach SHA‑256 tekshiriladi, mos kelsa `.part` fayl `<id>` ga qayta nomlanadi, mos kelmasa o'chiriladi.

- [ ] **Step 1: Failing testlar** (`MockClient` va vaqtinchalik papka bilan):
  - `'Wi‑Fi yo\'q -> blockedNoWifi'`.
  - `'to\'liq yuklash va hash to\'g\'ri -> done, fileFor qaytaradi'`.
  - `'hash noto\'g\'ri -> failedChecksum, fayl o\'chiriladi'`.
  - `'part fayl bor -> Range sarlavhasi yuboriladi va davom etadi'`.
- [ ] **Step 2:** `flutter test test/model_manager_test.dart` → FAIL.
- [ ] **Step 3:** `ModelManager` ni yozing. `models_screen.dart` dagi ro'yxatda har bir model nomi, hajmi (MB), nima uchun kerakligi va "Yuklab olish" tugmasi bo'ladi. Telefonda bo'sh joy model hajmining 1.2 baravaridan kam bo'lsa, ogohlantirish chiqadi.
- [ ] **Step 4:** Testni qayta ishga tushiring → PASS.
- [ ] **Step 5: Commit:** `feat(mobile): model yuklab olish menejeri`

### Task 6: Internetsiz AI va ma'lumot zaxirasi

**Files:**
- Create: `malika_app/lib/brain/gemma_provider.dart`, `malika_app/lib/knowledge/knowledge_store.dart`, `malika_app/lib/knowledge/context_builder.dart`
- Test: `malika_app/test/knowledge_store_test.dart`, `malika_app/test/context_builder_test.dart`

**Interfaces:**
- Consumes: `LlmProvider` (Task 3), `ModelManager.fileFor` (Task 5), `normalizeApostrophes` (Task 2).
- Produces:
  - `class GemmaProvider implements LlmProvider` (`id == 'offline'`) — `flutter_gemma` paketi orqali `gemma-3n` modelini, u bo'lmasa `gemma-small` modelini yuklaydi. Rasmni faqat `gemma-3n` qabul qiladi; aks holda `LlmException('no_vision')` tashlaydi.
  - `class KnowledgeStore { static Future<KnowledgeStore> open(String path, {int maxBytes = 200 * 1024 * 1024}); Future<void> add({required String source, required String title, required String body}); Future<List<KnowledgeHit>> search(String q, {int limit = 5}); Future<void> prune(); }`, bu yerda `class KnowledgeHit { String title, snippet, source; }`.
  - `String buildSystemPrompt(String base, List<KnowledgeHit> hits)`.

`BrainRouter` o'zgaradi: onlayn javob tugagach, savol-javob `KnowledgeStore.add(source:'online', ...)` ga yoziladi. Offline so'rovdan oldin `search` natijalari tizim promptiga qo'shiladi. Indeks va qidiruvdan oldin `normalizeApostrophes` qo'llanadi.

- [ ] **Step 1: Failing testlar** (`sqflite_common_ffi` bilan):
  - `'qo\'shilgan yozuv topiladi'` — `add(body:"Toshkent O'zbekiston poytaxti")` dan keyin `search('poytaxt')` natijasi bo'sh emas.
  - `'apostrof farqi'` — `o‘zbek` deb saqlab, `o'zbek` deb qidirilganda ham topiladi.
  - `'prune eng eskisini o\'chiradi'` — `maxBytes` kichik qilib 3 ta yozuv qo'shilganda birinchisi topilmaydi.
  - `context_builder_test`: hit'lar bo'sh bo'lsa, prompt `base` ga teng. Bo'lmasa, har bir `title` promptda bor.
- [ ] **Step 2:** `flutter test test/knowledge_store_test.dart test/context_builder_test.dart` → FAIL.
- [ ] **Step 3:** FTS5 jadvali bilan `KnowledgeStore` ni, `buildSystemPrompt` ni va `GemmaProvider` ni yozing. `BrainRouter` ni kengaytiring.
- [ ] **Step 4:** Testlarni qayta ishga tushiring → PASS. Qo'lda tekshirish: modelni yuklab, samolyot rejimida "Salom, qandaysan?" deb yozing → o'zbekcha javob keladi.
- [ ] **Step 5: Commit:** `feat(mobile): internetsiz Gemma va ma'lumot zaxirasi`

### Task 7: Telefon amallari va ruxsat oynasi

**Files:**
- Create: `malika_app/lib/actions/phone_action.dart`, `malika_app/lib/actions/action_parser.dart`, `malika_app/lib/actions/permission_gate.dart`, `malika_app/lib/actions/action_log.dart`, `malika_app/lib/actions/action_executor.dart`
- Test: `malika_app/test/action_parser_test.dart`, `malika_app/test/permission_gate_test.dart`

**Interfaces:**
- Consumes: `BrainEvent` (Task 3), `KnowledgeStore` ning bazasi (jurnal uchun alohida jadval).
- Produces:
  - `sealed class PhoneAction { String describeUz(); }`. Turlari: `OpenApp(String name)`, `Dial(String target)`, `ComposeSms(String target, String body)`, `SetAlarm(int hour, int minute, String? label)`, `OpenUrl(Uri url)`, `Torch(bool on)`, `Volume(int percent)`, `PcCommand(String command)`.
  - `({String text, PhoneAction? action}) parseAiReply(String full)` — javob oxiridagi ```` ```action {...}``` ```` blokini ajratib oladi. JSON buzilgan bo'lsa yoki `type` noma'lum bo'lsa, `action == null` qaytaradi va butun matn `text` ga tushadi.
  - `class PermissionGate { Future<bool> confirm(BuildContext c, PhoneAction a); }` — oyna matni: `"${a.describeUz()}? "`, tugmalari `Ha` va `Yo'q`. `barrierDismissible: true`; oyna javobsiz yopilsa → `false`.
  - `class ActionLog { Future<void> record(PhoneAction a, bool allowed, {String? error}); Future<List<ActionLogEntry>> recent(int n); }`
  - `abstract class ActionExecutor { Future<ActionResult> run(PhoneAction a); }` — Android'da `android_intent_plus`, `url_launcher` va `torch_light` orqali ishlaydi. `Dial` → `ACTION_DIAL`, `ComposeSms` → `ACTION_SENDTO smsto:`, `SetAlarm` → `AlarmClock.ACTION_SET_ALARM`. iOS'da `ActionResult.unsupported`.

Tizim promptiga amallar ro'yxati va JSON shakli qo'shiladi. Masalan: `{"type":"dial","target":"Onam"}`.

- [ ] **Step 1: Failing testlar.**
  - `parseAiReply` — to'g'ri `dial` bloki → `Dial('Onam')`, matndan blok olib tashlangan. Buzilgan JSON → `action == null`. Noma'lum `type` → `action == null`. Blok umuman yo'q → `action == null`.
  - `Dial('Onam').describeUz() == "Onamga qo'ng'iroq qilaymi"`.
  - `permission_gate_test` (widget testi): "Ha" bosilsa → `true`. Fon bosilib oyna yopilsa → `false`. Har ikkala holat `ActionLog` ga yoziladi.
  - Soxta `ActionExecutor` bilan: ruxsat `false` bo'lsa, `run` **chaqirilmaydi**.
- [ ] **Step 2:** `flutter test test/action_parser_test.dart test/permission_gate_test.dart` → FAIL.
- [ ] **Step 3:** Barcha klasslarni yozing va chat ekraniga ulang: AI javobi → `parseAiReply` → (amal bo'lsa) `PermissionGate` → `ActionExecutor` → natija chatga yoziladi.
- [ ] **Step 4:** Testlarni qayta ishga tushiring → PASS. Haqiqiy Android telefonda qo'lda tekshiring: "Onamga qo'ng'iroq qil" → ruxsat oynasi → raqam terish ekrani ochiladi, qo'ng'iroq **o'zi boshlanmaydi**.
- [ ] **Step 5: Commit:** `feat(mobile): ruxsat so'rab bajariladigan telefon amallari`

### Task 8: Ovoz — eshitish va gapirish

**Files:**
- Create: `malika_app/lib/voice/speech_input.dart`, `malika_app/lib/voice/speech_output.dart`, `malika_app/lib/voice/voice_controller.dart`
- Test: `malika_app/test/voice_controller_test.dart`

**Interfaces:**
- Consumes: `cleanForTts` (Task 2), `ModelManager.fileFor('vosk-uz' | 'mms-uz')` (Task 5).
- Produces:
  - `abstract class SpeechInput { Future<bool> isReady(); Stream<String> listen(); Future<void> stop(); }` — `VoskSpeechInput` orqali ishlaydi.
  - `abstract class SpeechOutput { Future<bool> isReady(); Future<void> speak(String text); Future<void> stop(); }` — `SherpaMmsOutput` orqali ishlaydi.
  - `class VoiceController { VoiceController(SpeechInput i, SpeechOutput o); Stream<String> finalTranscripts; Future<void> say(String aiText); }` — `say` matnni `cleanForTts` dan o'tkazadi. Foydalanuvchi gapira boshlasa, `speak` to'xtatiladi.

- [ ] **Step 1: Failing testlar** (soxtalar bilan): `say('**Salom**')` chaqirilsa, `speak('Salom.')` chaqiriladi. Model yo'q bo'lsa (`isReady == false`), `say` jim qoladi va `VoiceUnavailable` hodisasini chiqaradi. Tinglash paytida `speak` chaqirilsa, oldin `stop` chaqiriladi.
- [ ] **Step 2:** `flutter test test/voice_controller_test.dart` → FAIL.
- [ ] **Step 3:** Interfeyslarni va haqiqiy klasslarni yozing. Mikrofon tugmasini chat ekraniga ulang.
- [ ] **Step 4:** Testni qayta ishga tushiring → PASS. Qo'lda tekshirish: samolyot rejimida "Salom Malika" deyilsa → matnga aylanadi → o'zbekcha ovozda javob keladi.
- [ ] **Step 5: Commit:** `feat(mobile): o'zbekcha internetsiz ovoz`

### Task 9: Kompyuterdagi Malikaga ulanish

**Files:**
- Create: `malika_app/lib/pc_link/pc_link.dart`, `malika_app/lib/pc_link/pc_link_screen.dart`
- Modify: `malika_app/lib/actions/action_executor.dart` (`PcCommand` uchun)
- Test: `malika_app/test/pc_link_test.dart`

**Interfaces:**
- Consumes: `PhoneAction.PcCommand`, `PermissionGate` (Task 7).
- Produces: `abstract class PcSocket { void connect(Uri u); void emit(String e, Object d); Stream<(String, Object)> events; void dispose(); }` va `class PcLink { PcLink(PcSocket s); Future<void> connect(Uri panelUrl); Future<void> sendCommand(String text); Stream<String> logs; bool get connected; }`.

Kompyuterdagi `mobile_panel.py` ning mavjud hodisalari ishlatiladi: `command` (`{"text": ...}`) yuboriladi; `log`, `chat` va `status` qabul qilinadi. Manzil `mobile_scanner` yordamida QR koddan olinadi va sozlamalarda saqlanadi.

- [ ] **Step 1: Failing testlar** (soxta `PcSocket` bilan): `sendCommand('Telegramni och')` chaqirilsa, `emit('command', {'text':'Telegramni och'})` yuboriladi. Ulanmagan holatda `sendCommand` → `StateError`. Kelgan `log` hodisasi `logs` oqimida chiqadi.
- [ ] **Step 2:** `flutter test test/pc_link_test.dart` → FAIL.
- [ ] **Step 3:** `PcLink` ni yozing va `socket_io_client` bilan haqiqiy `PcSocket` ni yarating. QR skaner ekranini qo'shing.
- [ ] **Step 4:** Testni qayta ishga tushiring → PASS. Qo'lda tekshirish: kompyuterda `python main.py` ishga tushiring, telefonda QR'ni skanerlang va "Kompyuterda Telegramni och" deng → ruxsat oynasi → Telegram kompyuterda ochiladi.
- [ ] **Step 5: Commit:** `feat(mobile): kompyuterdagi Malikaga ulanish`

### Task 10: Onlayn qidiruv, rasm yaratish va mavzularni yangilash

**Files:**
- Modify: `malika_app/lib/brain/claude_provider.dart` (veb qidiruv vositasi)
- Create: `malika_app/lib/brain/image_generator.dart`, `malika_app/lib/knowledge/topic_sync.dart`
- Test: `malika_app/test/topic_sync_test.dart`, `malika_app/test/image_generator_test.dart`; `claude_provider_test.dart` ga qo'shimcha test

**Interfaces:**
- Consumes: `KnowledgeStore.add` (Task 6), `Connectivity` (Task 3), `BrainRouter` (Task 3), `SettingsStore` (Task 1).
- Produces:
  - `class ImageGenerator { ImageGenerator(http.Client c, SettingsStore s); Future<Uint8List> generate(String promptUz); }` — Gemini rasm modeli orqali ishlaydi. Model nomi `const geminiImageModel` konstantasida turadi; quruvchi uni Google hujjatlaridagi joriy rasm modelidan oladi. Internet bo'lmasa → `LlmException('offline')`.
  - `class TopicSync { TopicSync(BrainRouter b, KnowledgeStore k, Connectivity n, SettingsStore s); Future<int> runOnce(); }` — faqat Wi‑Fi'da ishlaydi. Har bir tanlangan mavzu bo'yicha onlayn AI'dan qisqa ma'lumot oladi va uni `source:'topic'` bilan saqlaydi. Natijada saqlangan yozuvlar sonini qaytaradi.
  - `SettingsStore` ga qo'shiladi: `Future<List<String>> topics(); Future<void> setTopics(List<String>)`.
  - Chat ekranida: "rasm chiz ..." so'rovi `ImageGenerator` ga yuboriladi; har bir AI javobi yonida "Saqla" tugmasi bor (`KnowledgeStore.add(source:'saved')`).

Claude so'roviga `tools: [{"type":"web_search_20260209","name":"web_search"}]` qo'shiladi. Natijalar `web_search_tool_result` bloklarida keladi; foydalanuvchiga faqat `text_delta` matni ko'rsatiladi.

- [ ] **Step 1: Failing testlar.**
  - `claude_provider_test`: so'rov tanasidagi `tools[0].type == 'web_search_20260209'`.
  - `topic_sync_test`: Wi‑Fi yo'q → `runOnce() == 0` va `BrainRouter` chaqirilmaydi. 2 ta mavzu bilan → `2`, zaxirada ikkalasi ham topiladi.
  - `image_generator_test`: `MockClient` base64 rasm qaytaradi → baytlar mos keladi. Internet yo'q → `LlmException` (`code == 'offline'`).
- [ ] **Step 2:** `flutter test test/topic_sync_test.dart test/image_generator_test.dart test/claude_provider_test.dart` → FAIL.
- [ ] **Step 3:** Klasslarni yozing. `TopicSync.runOnce` ilova ochilganda va har 12 soatda chaqiriladi (`Timer`, ilova ochiq bo'lganda). Sozlamalarga mavzular ro'yxati ekranini qo'shing.
- [ ] **Step 4:** Testlarni qayta ishga tushiring → PASS.
- [ ] **Step 5: Commit:** `feat(mobile): onlayn qidiruv, rasm yaratish va mavzular`

### Task 11: Reliz yig'ish va hajm tekshiruvi

**Files:**
- Modify: `malika_app/android/app/build.gradle.kts` (`minifyEnabled`, `shrinkResources`, ABI split), `malika_app/pubspec.yaml` (versiya `1.0.0+1`)
- Create: `malika_app/tool/check_size.dart`

- [ ] **Step 1:** `tool/check_size.dart <aab yo'li> <MB chegara>` skriptini yozing: fayl chegaradan katta bo'lsa, kod 1 bilan chiqadi.
- [ ] **Step 2:** Ishga tushiring: `flutter build appbundle --release && dart run tool/check_size.dart build/app/outputs/bundle/release/app-release.aab 60`. Kutilgan natija: `OK: NN MB <= 60 MB`.
- [ ] **Step 3:** Ishga tushiring: `flutter test`. Kutilgan natija: barcha testlar PASS.
- [ ] **Step 4: Commit:** `build(mobile): reliz sozlamalari va hajm tekshiruvi`
