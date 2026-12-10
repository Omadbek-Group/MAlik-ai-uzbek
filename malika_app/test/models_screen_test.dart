import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:malika_app/models/model_catalog.dart';
import 'package:malika_app/models/models_screen.dart';

void main() {
  testWidgets("har bir model nomi, hajmi va kerakli bo'sh joy ko'rsatiladi", (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: ModelsScreen(
        catalog: modelCatalog,
        isInstalled: (_) async => false,
        onDownload: (_) {},
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Gemma 3 1B (kichik)'), findsOneWidget);
    expect(find.textContaining('529 MB'), findsOneWidget);
    expect(find.textContaining("kamida 635 MB bo'sh joy"), findsOneWidget);
    expect(find.text('Tez orada'), findsOneWidget);
  });

  testWidgets('Yuklab olish tugmasi modelni qaytaradi', (tester) async {
    ModelSpec? picked;
    await tester.pumpWidget(MaterialApp(
      home: ModelsScreen(
        catalog: modelCatalog,
        isInstalled: (_) async => false,
        onDownload: (m) => picked = m,
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('download_gemma-small')));
    expect(picked?.id, 'gemma-small');
  });
}
