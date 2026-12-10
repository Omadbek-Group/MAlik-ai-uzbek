# Malika AI — Flutter telefon ilovasi (dizayn)

Sana: 2026-12-10 · Holat: tasdiqlash kutilmoqda

## 1. Maqsad va sabab

Ustoz Malikani faqat kompyuterda emas, telefonda ham ishlatmoqchi. Telefon ilovasi:

- **internetsiz ham ishlaydi**: AI modeli telefonning o'zida turadi;
- internet bo'lganda kerakli ma'lumotlarni **o'zi yuklab oladi**, keyin ularni internetsiz ishlatadi;
- **Play Market**ga chiqarilganda ilovaning hajmi kichik bo'ladi;
- rasm, internet va telefon bilan ishlaydi;
- **o'zbek tilida** yaxshi gapiradi va eshitib tushunadi;
- boshqa AI'larga (**Claude**, Gemini) va kompyuterdagi Malikaga ulanadi;
- har bir ishni **avval ruxsat so'rab**, keyin o'zi bajaradi.

Bu hujjat faqat telefon ilovasi haqida. Kompyuter Malikasini tuzatish, o'zbekcha ovozni yaxshilash va
kompyuterdagi plagin tizimi alohida hujjatlarda yoziladi.

## 2. Maqsadlar, maqsad emaslar, xato hisoblanadigan holatlar

**Maqsadlar (1-versiya)**
1. Yozma va ovozli chat. Internetsiz ham ishlaydi.
2. Internetsiz rasmni tushunish: rasmga qarab nima borligini aytadi.
3. Onlayn rejim: Gemini yoki Claude orqali kuchliroq javoblar, internetdan qidirish, rasm yaratish.
4. Telefon amallari: ilova ochish, qo'ng'iroq qilish, SMS yozish, eslatma va budilnik qo'yish,
   chiroqni yoqish. Har biri ruxsat oynasi orqali bajariladi.
5. Ma'lumot zaxirasi: onlayn olingan javoblar, qidiruv natijalari va foydalanuvchi tanlagan mavzular
   telefonga saqlanadi va internetsiz qidiriladi.
6. Kompyuterdagi Malikaga ulanish: bir xil Wi‑Fi tarmog'ida turib kompyuterga buyruq berish.
7. Play Market uchun yengil ilova: hajmi 60 MB dan oshmaydi, modellar keyin yuklab olinadi.

**Maqsad emaslar (1-versiyada yo'q)**
- Internetsiz rasm yoki video yaratish. Telefon bunga kuch yetkaza olmaydi, bu faqat onlayn rejimda bo'ladi.
- Video yaratish. Keyingi versiyalarda, onlayn rejimda qo'shiladi.
- iPhone'da telefon amallari. Ilova iPhone'da ham ochiladi, lekin 1-versiyada telefon amallari faqat
  Android'da ishlaydi. Apple bunga juda kam ruxsat beradi.
- Telefon nomidan SMS yoki qo'ng'iroqni **foydalanuvchi bosmasdan** yuborish.

**Xato hisoblanadigan holatlar (ishlasa ham muvaffaqiyatsiz)**
- Ruxsatsiz biror amal bajarilsa.
- Ilova o'rnatilishi bilan foydalanuvchidan so'ramay bir necha GB yuklab olsa.
- O'zbekcha javoblar tushunarsiz bo'lsa.
- Play Market siyosati sabab ilova rad etilsa.

## 3. Cheklovlar

- **Quruvchi kompyuterda Flutter, Android SDK va Java yo'q.** Ilovani yig'ishdan oldin Ustoz
  Flutter SDK va Android Studio'ni o'rnatishi kerak (~5–10 GB). Unga qadar kodni yozib bo'ladi,
  lekin telefonga o'rnatib sinab bo'lmaydi.
- **Kichik modellar o'zbekchani o'rtacha biladi.** Telefonga sig'adigan AI modellari ingliz tilidagidek
  yaxshi javob bermaydi. Shuning uchun internet bo'lsa, avtomatik ravishda onlayn modelga o'tiladi.
- **Play Market qoidalari.** SMS va qo'ng'iroqlar tarixini o'qish ruxsatini Google faqat standart
  SMS yoki telefon ilovalariga beradi. Shuning uchun Malika SMS va qo'ng'iroqni tizim oynasini
  ochib tayyorlab beradi, "Yuborish"ni foydalanuvchi bosadi.
- **Claude va Gemini pullik API.** Ular uchun Ustozning o'z API kaliti kerak. Kalit faqat telefonda,
  xavfsiz omborda saqlanadi.
- Telefon bilan kompyuter bir xil tarmoqda bo'lishi kerak. Kompyuterdagi panel allaqachon 5050-portda
  ishlaydi (`mobile_panel.py`, Socket.IO).

## 4. Variantlar

| Variant | Afzalligi | Kamchiligi |
|---|---|---|
| **Flutter** (tanlandi) | Android va iPhone uchun bitta kod; internetsiz AI uchun tayyor paketlar bor | Telefonni chuqur boshqarish uchun Android kodi ham kerak bo'ladi; mavjud kod faqat shablon |
| Kotlin (faqat Android) | Loyihada tayyor ilova bor; telefonni boshqarish oson | iPhone'da ishlamaydi |
| Kivy (Python) | Python kodini qayta ishlatadi | Ilova og'ir, sekin, Play Market uchun yomon |

Ustoz Flutter'ni tanladi, chunki ilova kelajakda iPhone'da ham ishlashi kerak.

## 5. Tuzilishi

```
malika_app/lib/
  main.dart
  app/            — mavzu, sahifalar yo'nalishi
  chat/           — chat ekrani, xabarlar, ovoz tugmasi
  brain/          — AI tanlovchi: internetsiz model / Gemini / Claude
  voice/          — eshitish (STT) va gapirish (TTS)
  actions/        — telefon amallari va ruxsat oynasi
  knowledge/      — ma'lumot zaxirasi (SQLite + qidiruv)
  models/         — model yuklab olish menejeri
  pc_link/        — kompyuterdagi Malikaga ulanish
  settings/       — API kalitlar, til, rejim
```

### 5.1 AI tanlovchi (`brain/`)
Barcha AI'lar uchun bitta umumiy qolip bor: `generate(xabarlar, rasm?) → javob oqimi`.
Uni uchta provayder bajaradi:
- **Internetsiz:** `flutter_gemma` paketi orqali Gemma modeli. Standart model kichik (~0.5–1 GB);
  rasmni tushunadigan kattaroq modelni (Gemma 3n, ~3 GB) foydalanuvchi xohlasa yuklab oladi.
- **Gemini:** Google API (kalit kerak).
- **Claude:** Anthropic Messages API (kalit kerak).

Qaysi AI ishlashini quyidagi qoida tanlaydi: internet bor va kalit kiritilgan bo'lsa, foydalanuvchi
tanlagan onlayn AI ishlaydi. Aks holda internetsiz model ishlaydi. Foydalanuvchi sozlamalarda
"faqat internetsiz" rejimini tanlab qo'yishi ham mumkin.

### 5.2 Ovoz (`voice/`)
- **Eshitish, internetsiz:** Vosk o'zbekcha modeli (~50 MB, yuklab olinadi).
- **Gapirish, internetsiz:** sherpa-onnx orqali MMS o'zbekcha ovozi (~100 MB, yuklab olinadi).
- **Onlayn:** sifatliroq ovoz kerak bo'lsa, Gemini ovozi ishlatiladi.
- Matn ovozga berilishidan oldin tozalanadi: o', g' harflari, raqamlar, belgilar. Kompyuterdagi
  `_premium_tts_preclean` mantig'i Dart'ga ko'chiriladi.

### 5.3 Telefon amallari va ruxsat (`actions/`)
AI har bir amalni so'rov sifatida qaytaradi, masalan: `{amal: "qo'ng'iroq", kimga: "Onam"}`.
Ilova shu so'rovni ko'rsatib, ruxsat so'raydi: **"Onamga qo'ng'iroq qilaymi? [Ha] [Yo'q]"**.
"Ha" bosilsa, amal Android tizimi orqali bajariladi.

1-versiyadagi amallar: ilova ochish, qo'ng'iroq oynasini ochish, SMS oynasini tayyorlash,
budilnik va eslatma qo'yish, veb sahifa ochish, chiroqni yoqish, ovoz balandligini o'zgartirish.
Har bir ruxsat jurnalga yoziladi: nima so'raldi, qachon, javob qanday bo'ldi.

### 5.4 Ma'lumot zaxirasi (`knowledge/`)
SQLite bazasi va matn bo'yicha qidiruv (FTS5) ishlatiladi. Unga quyidagilar saqlanadi:
- onlayn rejimda olingan savol-javoblar;
- foydalanuvchi "saqla" degan veb sahifalar va eslatmalar;
- foydalanuvchi tanlagan mavzular. Internet bo'lganda va Wi‑Fi'da bo'lganda bu mavzular bo'yicha
  ma'lumot yangilanadi.

Internetsiz savol berilganda avval zaxiradan qidiriladi, topilgan ma'lumot modelga qo'shib beriladi.
Zaxira hajmiga chegara qo'yiladi (standart 200 MB), eski yozuvlar o'chiriladi.

### 5.5 Model yuklab olish (`models/`)
- Birinchi ochilganda ilova modellarni ro'yxat bilan ko'rsatadi: nomi, hajmi, nima uchun kerakligi.
  Foydalanuvchi tanlaydi va yuklab oladi.
- Standart holatda yuklab olish faqat Wi‑Fi orqali bo'ladi. Yuklab olish uzilsa, qolgan joyidan
  davom etadi. Yuklangan fayl tekshiruv summasi (SHA‑256) bilan tekshiriladi.
- Shu tufayli Play Market'dagi ilovaning o'zi kichik qoladi.

### 5.6 Kompyuterga ulanish (`pc_link/`)
Kompyuterdagi panelga Socket.IO orqali ulanadi. Manzil panel ko'rsatadigan QR kod orqali olinadi.
Mavjud hodisalar ishlatiladi: `command`, `open_app`, `send_message`, `smart_home`.
Kompyuterda bajariladigan amallar uchun ham telefonda ruxsat oynasi chiqadi.

## 6. Xatolar bilan ishlash
- Model yuklanmagan bo'lsa va internet ham yo'q bo'lsa: "Internetsiz ishlash uchun modelni yuklab
  oling" degan xabar va yuklab olish tugmasi chiqadi.
- Onlayn AI xato bersa (kalit noto'g'ri, limit tugagan): avtomatik ravishda internetsiz modelga
  o'tiladi va foydalanuvchiga qisqa xabar ko'rsatiladi.
- Telefon xotirasi kam bo'lsa: kattaroq modelni yuklashdan oldin ogohlantiriladi.

## 7. Sinash
- Har bir qism uchun unit testlar: AI tanlovchi, ruxsat oqimi, zaxiradan qidirish, matnni tozalash.
- Telefon amallari haqiqiy Android telefonda qo'lda tekshiriladi.
- Ilova hajmi chegarasi tekshiriladi: `flutter build appbundle` natijasi 60 MB dan oshmasligi kerak.

## 8. Quruvchining o'zi hal qiladigan qarorlar
- Holat boshqaruvi (Riverpod yoki Provider) va papkalarning aniq nomlari.
- Ekranlarning ko'rinishi: kompyuterdagi Malika uslubida, qorong'i mavzu.
- Standart internetsiz modelning aniq varianti (o'zbekchada sinab ko'rib tanlanadi).

## 9. Qabul qilingan qarorlar (Claude'ning tanlovi, Ustoz tekshirib chiqishi kerak)
- 1-versiyada internetsiz rasm yoki video yaratilmaydi.
- SMS va qo'ng'iroqni foydalanuvchi o'zi "Yuborish" tugmasi bilan tasdiqlaydi.
- Modellar standart holatda faqat Wi‑Fi orqali yuklab olinadi.
- Ma'lumot zaxirasi 200 MB bilan cheklanadi.
- Telefon amallari 1-versiyada faqat Android'da ishlaydi.
