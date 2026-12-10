import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:malika_app/actions/permission_gate.dart';
import 'package:malika_app/actions/phone_action.dart';

Future<bool?> _open(WidgetTester tester, Future<void> Function() tapper) async {
  bool? result;
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => TextButton(
        onPressed: () async => result = await const PermissionGate().confirm(context, const Dial('Onam')),
        child: const Text('ochish'),
      ),
    ),
  ));
  await tester.tap(find.text('ochish'));
  await tester.pumpAndSettle();
  expect(find.text("Onamga qo'ng'iroq qilaymi?"), findsOneWidget);
  await tapper();
  await tester.pumpAndSettle();
  return result;
}

void main() {
  testWidgets('"Ha" bosilsa true', (tester) async {
    expect(await _open(tester, () => tester.tap(find.text('Ha'))), isTrue);
  });

  testWidgets('"Yo\'q" bosilsa false', (tester) async {
    expect(await _open(tester, () => tester.tap(find.text("Yo'q"))), isFalse);
  });

  testWidgets('oyna javobsiz yopilsa false', (tester) async {
    expect(await _open(tester, () => tester.tapAt(const Offset(5, 5))), isFalse);
  });
}
