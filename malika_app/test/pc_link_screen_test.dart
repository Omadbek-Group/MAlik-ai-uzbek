import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:malika_app/pc_link/pc_link_screen.dart';

void main() {
  testWidgets("manzilni qo'lda kiritib ulanish", (tester) async {
    Uri? asked;
    await tester.pumpWidget(MaterialApp(
      home: PcLinkScreen(
        connected: false,
        initialUrl: null,
        onConnect: (u) async => asked = u,
      ),
    ));

    await tester.enterText(find.byKey(const Key('pc_url')), 'http://192.168.1.17:5050');
    await tester.tap(find.byKey(const Key('pc_connect')));
    await tester.pumpAndSettle();

    expect(asked.toString(), 'http://192.168.1.17:5050');
  });

  testWidgets("noto'g'ri manzil ulanishga yuborilmaydi", (tester) async {
    Uri? asked;
    await tester.pumpWidget(MaterialApp(
      home: PcLinkScreen(connected: false, initialUrl: null, onConnect: (u) async => asked = u),
    ));

    await tester.enterText(find.byKey(const Key('pc_url')), 'salom');
    await tester.tap(find.byKey(const Key('pc_connect')));
    await tester.pumpAndSettle();

    expect(asked, isNull);
    expect(find.textContaining("Manzil noto'g'ri"), findsOneWidget);
  });
}
