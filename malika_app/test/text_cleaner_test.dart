import 'package:flutter_test/flutter_test.dart';
import 'package:malika_app/voice/text_cleaner.dart';

void main() {
  test('apostroflar birxillashadi', () {
    expect(normalizeApostrophes('o‘g‘il O`zbek g’alaba'), "o'g'il O'zbek g'alaba");
  });

  test('markdown, takroriy belgilar va emoji olib tashlanadi', () {
    expect(cleanForTts('**Salom**!!! 😀'), 'Salom!');
  });

  test('kod bloki olib tashlanadi va oxiriga nuqta qo\'yiladi', () {
    expect(cleanForTts('```x=1``` tayyor'), 'tayyor.');
  });

  test("URL'dagi nuqta so'z bilan o'qiladi", () {
    expect(cleanForTts('sayt: https://a.uz'), contains('a nuqta uz'));
  });

  test("bo'sh matn bo'sh qoladi", () {
    expect(cleanForTts(''), '');
    expect(cleanForTts('   '), '');
  });

  test('HTML teglari olib tashlanadi', () {
    expect(cleanForTts('<b>Ha</b> albatta'), 'Ha albatta.');
  });
}
