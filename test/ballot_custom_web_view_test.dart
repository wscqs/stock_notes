import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:stock_notes/app/modules/ballot/controllers/ballot_controller.dart';
import 'package:stock_notes/app/modules/ballot/views/ballot_view.dart';
import 'package:stock_notes/common/langs/translation_library.dart';

void main() {
  testWidgets('adds a custom web entry from the app bar dialog',
      (tester) async {
    final controller = BallotController.withCache(
      cacheReader: () => const [],
      cacheWriter: (_) {},
    );
    Get.put(controller);
    addTearDown(Get.reset);
    await tester.pumpWidget(GetMaterialApp(
      translations: TranslationLibrary(),
      locale: TranslationLibrary.fallbackLocale,
      fallbackLocale: TranslationLibrary.fallbackLocale,
      home: const BallotView(),
    ));

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(find.text('新增网页'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('ballot_title_field')), '我的网页');
    await tester.enterText(
        find.byKey(const Key('ballot_url_field')), 'https://example.com');
    await tester.tap(find.text('确认'));
    await tester.pumpAndSettle();

    expect(find.text('我的网页'), findsOneWidget);
    expect(controller.items.last.isCustom, isTrue);
    expect(find.byType(Slidable), findsOneWidget);
  });

  testWidgets('shows integration instructions and validates input',
      (tester) async {
    final controller = BallotController.withCache(
      cacheReader: () => const [],
      cacheWriter: (_) {},
    );
    Get.put(controller);
    addTearDown(Get.reset);
    await tester.pumpWidget(GetMaterialApp(
      translations: TranslationLibrary(),
      locale: TranslationLibrary.fallbackLocale,
      fallbackLocale: TranslationLibrary.fallbackLocale,
      home: const BallotView(),
    ));
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ballot_bridge_help')));
    await tester.pumpAndSettle();
    expect(find.textContaining('StockNotesBridge.openStock'), findsOneWidget);
    expect(find.textContaining('"name"'), findsNothing);
    expect(find.textContaining('"market"'), findsNothing);
    expect(find.textContaining('"code":"600000"'), findsOneWidget);
    await tester.tap(find.text('知道了'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认'));
    await tester.pumpAndSettle();
    expect(controller.items.where((item) => item.isCustom), isEmpty);
    expect(find.text('请输入标题'), findsOneWidget);
  });

  testWidgets('custom entry deletion requires confirmation', (tester) async {
    final controller = BallotController.withCache(
      cacheReader: () => const [
        {'title': '我的网页', 'url': 'https://example.com'}
      ],
      cacheWriter: (_) {},
    );
    Get.put(controller);
    addTearDown(Get.reset);
    await tester.pumpWidget(GetMaterialApp(
      translations: TranslationLibrary(),
      locale: TranslationLibrary.fallbackLocale,
      fallbackLocale: TranslationLibrary.fallbackLocale,
      home: const BallotView(),
    ));
    await tester.drag(find.byType(Slidable), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.byType(SlidableAction), findsOneWidget);
    await tester.tap(find.text('删除'));
    await tester.pumpAndSettle();
    expect(find.text('确认删除'), findsOneWidget);
    expect(controller.items.last.isCustom, isTrue);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(controller.items.last.isCustom, isTrue);

    await tester.drag(find.byType(Slidable), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.byType(SlidableAction), findsOneWidget);
    await tester.tap(find.text('删除'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, '删除'));
    await tester.pumpAndSettle();
    expect(controller.items.where((item) => item.isCustom), isEmpty);
    expect(find.text('我的网页'), findsNothing);
  });
}
