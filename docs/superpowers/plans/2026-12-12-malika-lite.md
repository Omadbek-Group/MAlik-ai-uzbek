# Malika Lite Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Internetsiz modellar Ustozning ochiq Hugging Face repo'sidan tokensiz yuklansin; Malika o'zi taklif qilsin, litsenziyaga rozilik so'rasin va yuklashni foiz bilan ko'rsatsin.

**Architecture:** GitHub Actions bir martalik ish bilan Gemma `.litertlm` fayllarini yopiq HF repolardan `<HF_USER>/malika-lite` ochiq repo'ga ko'chiradi (Ustozning sekin internetidan o'tmaydi). Ilovada katalog shu repo'ga qaraydi, `gated`/`hfToken` yo'li olib tashlanadi. Yangi `ModelInstaller` (sof Dart: qachon taklif qilish) va `runInstallFlow` (dialoglar: taklif → litsenziya → foizli yuklash) chat ekrani va Modellar ekrani tomonidan ishlatiladi.

**Tech Stack:** Flutter/Dart (riverpod, http, connectivity_plus, crypto), Python 3.11 + `huggingface_hub` (GitHub Actions'da).

**Spec:** `docs/superpowers/specs/2026-12-12-malika-lite-design.md`

**Ish joyi:** `origin/main` dan `malika-lite` branch'idagi git worktree (`D:\Malika_ai` repo). Unda `malika_app/lib`, `malika_app/test`, `malika_app/tool` to'liq bor. APK yig'ish uchun `D:\Malika_ai\malika_app\android\key.properties`, `malika-upload.jks` va `local.properties` worktree'dagi `malika_app/android/` ga nusxalanadi (ular gitignore'da). Testlar: `cd malika_app && flutter test`.

## Global Constraints

- Foydalanuvchidan hech qachon token yoki kalit so'ralmaydi (HF token maydoni Sozlamalardan olib tashlanadi).
- Litsenziyaga rozilik so'ralmay yuklash boshlanmaydi; rozilik bir marta saqlanadi.
- So'ramasdan mobil internetda yuklanmaydi.
- Model ID'lari o'zgarmaydi: `gemma-small`, `gemma-3n`, `vosk-uz` (o'rnatilgan papkalar va `GemmaProvider` ularga bog'liq).
- Nomlar: **Malika Lite** (Gemma 3 1B asosida), **Malika Pro** (Gemma 3n E2B asosida). "Gemma asosida" va litsenziya havolasi `https://ai.google.dev/gemma/terms` ko'rinadi.
- Barcha foydalanuvchi matnlari o'zbekcha (lotin).
- Versiya: `1.0.3+4`.

## Review Focus

- Yuklash o'rtasida internet uzilsa: xato xabari chiqadi, keyingi urinish `.part` dan davom etadi (mavjud ModelManager xulqi) — Task 5 testi: `failed` holatida xabar.
- Rad etilgan taklif har ochilishda qaytmasin: 3 kun kutadi — Task 4 testi.
- Model allaqachon o'rnatilgan bo'lsa taklif chiqmasin (Lite yoki Pro bittasi yetarli) — Task 4 testi.
- Mobil internetda "Ha, yukla" o'rniga ikki tanlov ko'rinadi va mobil tanlov `allowMobileData: true` bilan yuklaydi — Task 5 testi.
- SHA-256 mos kelmasa model ishlatilmaydi va foydalanuvchiga aytiladi — Task 5 testi (`failedChecksum`).

---

### Task 1: Modellarni HF'ga ko'chiruvchi GitHub Actions ishi

**Files:**
- Create: `scripts/mirror_malika_lite.py`
- Create: `.github/workflows/mirror-malika-lite.yml`

**Interfaces:**
- Produces: HF repo `<HF_USER>/malika-lite` (public, `model` turi) ichida `gemma3-1b-it-int4.litertlm`, `gemma-3n-E2B-it-int4.litertlm`, `LICENSE`, `NOTICE`, `README.md`; ish xulosasida (`$GITHUB_STEP_SUMMARY`) har fayl uchun `nom | bytes | sha256`. Task 2 shu qiymatlardan foydalanadi.

- [ ] **Step 1: Skriptni yozish.** `python scripts/mirror_malika_lite.py --dest <HF_USER>/malika-lite` — `HF_TOKEN` env'dan; `huggingface_hub.HfApi`: `create_repo(dest, repo_type="model", private=False, exist_ok=True)`; manbalar: `litert-community/Gemma3-1B-IT:gemma3-1b-it-int4.litertlm`, `google/gemma-3n-E2B-it-litert-lm:gemma-3n-E2B-it-int4.litertlm`; har biri `hf_hub_download` → sha256 (1 MB bo'laklarda) → `upload_file`; `NOTICE` matni aynan: `Gemma is provided under and subject to the Gemma Terms of Use found at ai.google.dev/gemma/terms`; `LICENSE` — Gemma Terms of Use havolasi va Prohibited Use Policy havolasi (`ai.google.dev/gemma/prohibited_use_policy`); `README.md` — "Malika Lite / Malika Pro — Gemma asosida", fayllar jadvali (bytes, sha256). `--dry-run` bayrog'i: yuklamaydi, faqat rejani chiqaradi.
- [ ] **Step 2: Lokal tekshiruv.** Run: `python -I scripts/mirror_malika_lite.py --dest test/x --dry-run` — Expected: 5 ta fayl rejasi chiqadi, tarmoqqa murojaat yo'q, exit 0.
- [ ] **Step 3: Workflow.** `workflow_dispatch` (input `dest`), `ubuntu-latest`, Python 3.11, `pip install huggingface_hub==0.*`, `env: HF_TOKEN: ${{ secrets.HF_TOKEN }}`, skriptni ishga tushiradi.
- [ ] **Step 4: Commit** (`scripts/mirror_malika_lite.py`, `.github/workflows/mirror-malika-lite.yml`) va main'ga push (workflow faqat default branch'da qo'lda ishga tushadi).
- [ ] **Step 5: Ustoz qadamlari (Claude bajarmaydi).** HF'da ikkala manba repo litsenziyasini qabul qilish; `write` huquqli token yaratish; GitHub repo Settings → Secrets → `HF_TOKEN`; Actions → "mirror-malika-lite" → Run, `dest` = `<HF_USER>/malika-lite`. Expected: ish yashil, HF sahifasida 5 fayl, xulosada 2 qator bytes/sha256.

### Task 2: Katalog o'z repo'mizga, token yo'li olib tashlanadi

**Files:**
- Modify: `malika_app/lib/models/model_catalog.dart`, `malika_app/lib/models/model_manager.dart`, `malika_app/lib/app/bootstrap.dart`, `malika_app/lib/settings/settings_screen.dart`, `malika_app/lib/settings/settings_store.dart`
- Test: `malika_app/test/model_manager_test.dart`, `malika_app/test/settings_screen_test.dart`, `malika_app/test/settings_store_test.dart`, Create: `malika_app/test/model_catalog_test.dart`

**Interfaces:**
- Consumes: Task 1 xulosasidagi bytes/sha256.
- Produces: `const String malikaModelsRepo = 'https://huggingface.co/<HF_USER>/malika-lite/resolve/main';` (model_catalog.dart); `ModelSpec` dan `gated` maydoni olib tashlanadi; `ModelManager(http.Client, Directory, Connectivity)` (hfToken parametrisiz).

- [ ] **Step 1: Failing test** `model_catalog_test.dart`:
  - `"LLM modellar o'z repo'mizdan, sha256 bilan"`: har `kind` `llm`/`llmVision` uchun `f.url.startsWith('$malikaModelsRepo/')` va `f.sha256 != null`.
  - `"nomlar: Malika Lite va Malika Pro"`: `gemma-small` title `'Malika Lite'`, `gemma-3n` title `'Malika Pro'`; purpose ikkalasida `'Gemma'` so'zini o'z ichiga oladi.
- [ ] **Step 2: Run** `flutter test test/model_catalog_test.dart` — Expected: FAIL (`malikaModelsRepo` aniqlanmagan).
- [ ] **Step 3: Implement.** Katalog: Lite purpose `"Internetsiz yozma suhbat. Gemma 3 1B asosida."`, Pro purpose `"Internetsiz kuchliroq suhbat va rasmni tushunish. Gemma 3n asosida, 6 GB+ RAM kerak."`; URL `'$malikaModelsRepo/<fayl>'`, bytes/sha256 Task 1'dan. `gated` va HF token: `ModelManager` dan `_hfToken`/`authorization`/`'hf_token'` xatosi, `bootstrap` dan `huggingFaceToken:` va `hfToken:` argumentlari, Sozlamalar ekranidan `hf_token` maydoni, `SettingsStore` dan `hfToken`/`setHfToken` olib tashlanadi. Testlardan gated testlar (`model_manager_test.dart` 119–131-qatorlar) va HF token qismlari olib tashlanadi.
- [ ] **Step 4: Run** `flutter test` — Expected: hammasi PASS.
- [ ] **Step 5: Commit** "feat(mobile): Malika Lite/Pro o'z HF repo'mizdan, tokensiz".

### Task 3: Rozilik va rad etish sanasi sozlamalarda

**Files:**
- Modify: `malika_app/lib/settings/settings_store.dart`
- Test: `malika_app/test/settings_store_test.dart`

**Interfaces:**
- Produces: `Future<bool> gemmaLicenseAccepted()`, `Future<void> setGemmaLicenseAccepted()`, `Future<DateTime?> liteOfferDeclinedAt()`, `Future<void> setLiteOfferDeclinedAt(DateTime t)` (kalitlar `gemma_license_accepted`, `lite_offer_declined_at`, ISO-8601).

- [ ] **Step 1: Failing test** `"litsenziya roziligi saqlanadi"`: boshida `false`, `setGemmaLicenseAccepted()` dan keyin `true`; `"taklif rad etilgan sana saqlanadi"`: `DateTime.utc(2026,12,12,10)` yozib, o'shani o'qiydi.
- [ ] **Step 2: Run** — Expected: FAIL. **Step 3: Implement** (mavjud `topicsSyncedAt` uslubida). **Step 4: Run** — PASS. **Step 5: Commit.**

### Task 4: `ModelInstaller` — qachon taklif qilish

**Files:**
- Create: `malika_app/lib/models/model_installer.dart`
- Test: `malika_app/test/model_installer_test.dart`

**Interfaces:**
- Consumes: Task 3 metodlari; `Future<File?> Function(String id) fileFor`.
- Produces: `class ModelInstaller { ModelInstaller({required Future<File?> Function(String) fileFor, required SettingsStore settings}); Future<bool> needsOfflineModel(); Future<bool> shouldOfferLite({DateTime? now}); Future<void> declineLite({DateTime? now}); static const snooze = Duration(days: 3); }`

- [ ] **Step 1: Failing tests:**
  - `"model yo'q -> taklif qilinadi"` → `shouldOfferLite()` `true`.
  - `"Lite yoki Pro o'rnatilgan -> taklif yo'q"` (`fileFor('gemma-small')` yoki `fileFor('gemma-3n')` fayl qaytarsa) → `false`.
  - `"rad etilgach 3 kun ichida taklif yo'q, keyin yana bor"`: `declineLite(now: t)`; `shouldOfferLite(now: t + 2 kun)` `false`; `t + 3 kun` `true`.
- [ ] **Step 2: Run** — FAIL. **Step 3: Implement.** **Step 4: Run** — PASS. **Step 5: Commit.**

### Task 5: `runInstallFlow` — taklif, litsenziya, foizli yuklash

**Files:**
- Create: `malika_app/lib/models/install_flow.dart`
- Test: `malika_app/test/install_flow_test.dart`

**Interfaces:**
- Consumes: `ModelSpec`, `DownloadProgress`/`DownloadState`, `Connectivity`, Task 3–4.
- Produces: `Future<DownloadState?> runInstallFlow(BuildContext context, {required ModelSpec model, required Connectivity net, required SettingsStore settings, required Stream<DownloadProgress> Function(ModelSpec, {bool allowMobileData}) download, ModelInstaller? installer, bool askFirst = true})` — `null` = foydalanuvchi voz kechdi. `askFirst: false` Modellar ekranida (tugma bosilgan, taklif dialogi o'tkazib yuboriladi, lekin mobil internet ogohlantirishi va litsenziya qoladi). Rad etilsa va `installer != null` bo'lsa `installer.declineLite()`.

Matnlar (aniq):
- Taklif (Wi‑Fi): sarlavha `'${model.title}'`, matn `"Internetsiz ishlash uchun ${model.title}'ni (${formatMb(model.bytes)}) yuklab olaymi?"`, pastida `'Gemma asosida · litsenziya'`; tugmalar `'Keyinroq'`, `'Ha, yukla'`.
- Mobil internet: matn oxiriga `"\nHozir mobil internetdasiz."`; tugmalar `"Wi‑Fi'da yuklayman"` (= voz kechish), `'Mobil internetda yukla'`.
- Litsenziya (faqat `gemmaLicenseAccepted()` false bo'lsa): sarlavha `'Gemma litsenziyasi'`, matn `"Bu model Google'ning Gemma modeli asosida. Undan foydalanish Gemma foydalanish shartlari va taqiqlangan foydalanish qoidalariga bo'ysunadi."`, havola `https://ai.google.dev/gemma/terms` (`url_launcher`); tugmalar `'Bekor qilish'`, `'Roziman'`.
- Progress dialogi (yopib bo'lmaydi): `'Yuklanmoqda: $p% (${formatMb(received)} / ${formatMb(total)})'` va `LinearProgressIndicator`.
- Natija SnackBar: `done` → `"${model.title} tayyor. Endi internetsiz ham ishlayman."`; `failedChecksum` → `"Fayl buzilib yuklandi, qaytadan urinib ko'ring."`; `failed` → `"Yuklab bo'lmadi (${p.error}). Internet bo'lganda qayta urinib ko'ring — to'xtagan joyidan davom etadi."`.

- [ ] **Step 1: Failing widget tests** (`MemorySecretStore`, `FakeConnectivity`, soxta `download` stream):
  - `"Wi‑Fi'da taklif hajm bilan chiqadi"`: `find.textContaining('560 MB')` (bytes = 560*1024*1024), `find.text('Ha, yukla')`.
  - `"mobil internetda ikki tanlov, mobil tanlov allowMobileData bilan yuklaydi"`: `find.text('Mobil internetda yukla')` bosiladi → soxta download `allowMobileData == true` bilan chaqirilgan.
  - `"birinchi marta litsenziya so'raladi, ikkinchi marta yo'q"`.
  - `"Bekor qilish -> yuklanmaydi va null qaytadi"`.
  - `"Keyinroq -> installer.declineLite chaqiriladi"`.
  - `"progress foizi ko'rinadi"`: stream `DownloadProgress(50, 100, running)` → `find.textContaining('50%')`.
  - `"failedChecksum -> xabar"` va `"failed(network) -> davom etadi degan xabar"`.
- [ ] **Step 2: Run** — FAIL. **Step 3: Implement.** **Step 4: Run** — PASS. **Step 5: Commit.**

### Task 6: Ulash — chat ekrani o'zi taklif qiladi, Modellar ekrani oqimdan foydalanadi

**Files:**
- Modify: `malika_app/lib/app/malika_app.dart` (provider), `malika_app/lib/main.dart`, `malika_app/lib/app/bootstrap.dart`, `malika_app/lib/chat/chat_screen.dart`, `malika_app/lib/chat/chat_controller.dart`, `malika_app/lib/models/models_screen.dart`, `malika_app/pubspec.yaml`
- Test: `malika_app/test/chat_controller_test.dart`, `malika_app/test/models_screen_test.dart`, `malika_app/test/app_test.dart`

**Interfaces:**
- Consumes: Task 4–5.
- Produces: `final liteOfferProvider = Provider<Future<void> Function(BuildContext)?>((ref) => null);` — `Services` uni beradi: `shouldOfferLite()` bo'lsa `runInstallFlow(context, model: <gemma-small spec>, installer: ..., ...)`. `ModelsScreen.onDownload` turi `void Function(BuildContext, ModelSpec)` bo'ladi va `Services.modelsScreen` uni `runInstallFlow(..., askFirst: false)` ga ulaydi; yuklash tugagach ro'yxat yangilanadi (`setState` uchun `ModelsScreen` `StatefulWidget` bo'ladi).

- [ ] **Step 1: Failing tests:**
  - `app_test`: `liteOfferProvider` soxta funksiya bilan override → birinchi kadrdan keyin bir marta chaqiriladi.
  - `chat_controller_test`: `NoProviderAvailable` xabari aynan `"Internet yo'q, internetsiz model esa hali yuklanmagan. Internet bo'lganda Malika Lite'ni yuklab olishni taklif qilaman."`.
  - `models_screen_test`: "Yuklab olish" bosilganda `onDownload(context, spec)` chaqiriladi.
- [ ] **Step 2: Run** — FAIL. **Step 3: Implement** (chat ekranida `WidgetsBinding.instance.addPostFrameCallback` orqali, faqat `initState`'da bir marta). `pubspec.yaml` versiya `1.0.3+4`. **Step 4: Run** `flutter test` — hammasi PASS. **Step 5: Commit.**

### Task 7: Yig'ish, telefonda sinov, main'ga yuborish

- [ ] **Step 1:** Imzo fayllarini worktree'ga nusxalash; `flutter build apk --release` va `flutter build appbundle --release`. Expected: ikkalasi `√ Built`; `apksigner verify --print-certs` → `CN=Malika AI`; `aapt2 dump badging` → `versionName='1.0.3'`.
- [ ] **Step 2:** `D:\APK\Malika-1.0.3-release.apk` va `.aab` ga nusxalash.
- [ ] **Step 3 (Ustoz):** telefonda: Wi‑Fi'da ilovani ochish → taklif chiqadi → "Ha, yukla" → litsenziya → "Roziman" → foiz o'sadi → tayyor xabari; parvoz rejimida savol berib internetsiz javob olish. Expected: hammasi ishlaydi.
- [ ] **Step 4:** Spec va plan fayllarini qo'shib, `malika-lite` branch'ini main'ga push (`git push origin malika-lite:main`, fast-forward).
