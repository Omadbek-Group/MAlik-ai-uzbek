import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

  test("budilnik qo'yish ruxsati bor (aks holda SET_ALARM SecurityException beradi)", () {
    expect(manifest, contains('com.android.alarm.permission.SET_ALARM'));
  });

  test("kompyuter paneliga oddiy http orqali ulanishga ruxsat bor", () {
    expect(manifest, contains('android:usesCleartextTraffic="true"'));
  });

  test("taqiqlangan ruxsatlar yo'q", () {
    for (final p in ['SEND_SMS', 'CALL_PHONE', 'READ_SMS', 'READ_CALL_LOG']) {
      expect(manifest, isNot(contains('android.permission.$p')));
    }
  });
}
