import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:malika_app/app/malika_app.dart';

void main() {
  testWidgets('ilova chat ekranini ochadi', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MalikaApp()));
    await tester.pumpAndSettle();

    expect(find.text('Malika'), findsOneWidget);
    expect(find.byKey(const Key('chat_input')), findsOneWidget);
  });
}
