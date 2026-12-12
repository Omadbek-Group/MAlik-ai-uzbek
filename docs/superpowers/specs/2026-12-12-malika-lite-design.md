# Malika Lite — internetsiz model o'zimizdan (qisqa dizayn)

Sana: 2026-12-12 · Holat: tasdiqlangan

## Maqsad va sabab
Hozir ilova Gemma'ni Hugging Face'dagi yopiq (gated) repolardan yuklaydi: har bir foydalanuvchi
HF'da ro'yxatdan o'tib, litsenziyani qabul qilib, tokenini kiritishi kerak. Oddiy foydalanuvchi buni
qila olmaydi. Ustoz istaydi: Malika internetsiz modelni **o'zimizning manbadan o'zi** yuklab olsin,
foydalanuvchi faqat litsenziyaga rozilik bersin, qolgani avtomatik.

## Maqsadlar
- Ustozning HF akkauntida ochiq `<user>/malika-lite` repo: Gemma 3 1B va Gemma 3n E2B `.litertlm`
  fayllari, Gemma litsenziyasi va "Gemma asosida" izohi bilan.
- Ilovada: **Malika Lite** (Gemma 3 1B, ~560 MB) va **Malika Pro** (Gemma 3n E2B, ~3.6 GB),
  tokensiz yuklanadi, SHA-256 tekshiriladi. Vosk o'zbekcha eshitish modeli o'z joyida qoladi.
- Internetsiz model yo'q bo'lsa Malika o'zi taklif qiladi: "Internetsiz ishlash uchun Malika Lite'ni
  (560 MB) yuklab olaymi?"; mobil internetda Wi‑Fi kutishni taklif qiladi.
- Yuklashdan oldin Gemma litsenziyasi oynasi (qisqa mazmun + to'liq matnga havola) va "Roziman".
  Rozilik bir marta saqlanadi.
- Yuklash foiz bilan ko'rsatiladi; tugagach internetsiz chat o'zi ishlaydi.

## Maqsad emas
- Akkaunt, Railway server, tariflar (keyingi alohida ish).
- O'zimiz model o'qitish (fine-tune). Malika Lite — Gemma + Malika xarakteri (system prompt).

## Xato hisoblanadi
- Foydalanuvchidan token yoki kalit so'ralsa.
- Litsenziyaga rozilik so'ralmay yuklansa.
- So'ramasdan mobil internetda yuzlab MB yuklansa.

## Cheklovlar
- Gemma Terms of Use: qayta tarqatishda litsenziya matni va cheklovlar ro'yxati birga berilishi,
  "Gemma asosida" deb ko'rsatilishi kerak.
- Asl fayllarni yuklash uchun Ustozning HF akkaunti Gemma litsenziyasini qabul qilgan bo'lishi kerak.
- HF tokenini Ustoz o'zi terminalda kiritadi; Claude uni ko'rmaydi.

## Variantlar
| Variant | Afzalligi | Kamchiligi |
|---|---|---|
| **Ustozning Hugging Face repo'si** (tanlandi) | bepul, tez CDN, eng oddiy | havola ochiq — lekin model baribir ochiq Gemma |
| Cloudflare R2 + Railway | faqat akkauntdagilar yuklaydi | ko'p sozlash, yana bir akkaunt |
| Railway'ning o'zida | bitta joy | katta fayllar sekin va qimmat |

Ustoz A'ni tanladi: eng oddiy va bepul.

## Quruvchiga qoldirilgan
- Repo nomi Ustozning HF foydalanuvchi nomiga qarab; URL bitta konstantada.
- Wi‑Fi aniqlash `connectivity_plus` orqali.
- Mavjud `gated`/`hfToken` yo'li olib tashlanadi yoki faqat ochiq repolar uchun ishlatilmaydi.
