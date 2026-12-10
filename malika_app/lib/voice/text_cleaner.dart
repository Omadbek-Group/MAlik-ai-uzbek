/// O'zbekcha matnni ovozga (TTS) va qidiruvga tayyorlash.
///
/// Mantiq kompyuterdagi `main.py` → `_premium_tts_preclean` bilan bir xil.
library;

final _curlyApostrophes = RegExp('[\u2018\u2019\u02BB\u02BC]');
final _letterBacktick = RegExp(r'(?<=\p{L})`(?=\p{L})', unicode: true);

/// `o‘`, `o’`, `oʻ`, `` o` `` → `o'`.
String normalizeApostrophes(String text) => text
    .replaceAll(_curlyApostrophes, "'")
    .replaceAll(_letterBacktick, "'");

final _codeBlock = RegExp(r'```[\s\S]*?```');
final _htmlTag = RegExp(r'<[^>]+>');
final _backticks = RegExp('`+');
final _url = RegExp(r'https?://\S+');
final _repeatedEnd = RegExp(r'([.!?])\1+');
final _repeatedComma = RegExp(r',{2,}');
final _markdown = RegExp(r'[*_#>\[\](){}]+');
final _emoji = RegExp(
  '[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE0F}\u{200D}]+',
  unicode: true,
);
final _spaceBeforePunct = RegExp(r'\s+([.!?,:;])');
final _spaces = RegExp(r'\s+');

String cleanForTts(String text) {
  var t = text.replaceAll(_codeBlock, ' ');
  t = t.replaceAll(_htmlTag, ' ');
  t = normalizeApostrophes(t);
  t = t.replaceAll(_backticks, ' ');
  t = t.replaceAllMapped(
    _url,
    (m) => ' ${m.group(0)!.replaceAll('.', ' nuqta ')} ',
  );
  t = t.replaceAllMapped(_repeatedEnd, (m) => m.group(1)!);
  t = t.replaceAll(_repeatedComma, ',');
  t = t.replaceAll(_markdown, ' ');
  t = t.replaceAll(_emoji, ' ');
  t = t.replaceAll(_spaces, ' ').trim();
  t = t.replaceAllMapped(_spaceBeforePunct, (m) => m.group(1)!);
  if (t.isEmpty) return '';
  if (!'.!?'.contains(t[t.length - 1])) t = '$t.';
  return t;
}
