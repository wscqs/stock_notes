import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stock_notes/app/modules/stockedit/views/stock_ext_link_picker_dialog.dart';
import 'package:stock_notes/common/langs/translation_library.dart';
import 'package:stock_notes/common/web/stock_ext_links.dart';
import 'package:stock_notes/utils/qs_cache.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory cacheDir;

  setUpAll(() async {
    cacheDir = await Directory.systemTemp.createTemp('stock_picker_test');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => cacheDir.path,
    );
    SharedPreferences.setMockInitialValues({});
    await QsCache.preInit();
  });

  setUp(() async {
    await Hive.box('qs_cache').clear();
    Get.reset();
  });

  tearDown(() async {
    while (Get.isDialogOpen ?? false) {
      Get.back();
      await Future<void>.delayed(Duration.zero);
    }
    Get.reset();
  });

  tearDownAll(() async {
    await Hive.close();
    await cacheDir.delete(recursive: true);
  });

  Future<void> pumpPicker(WidgetTester tester) async {
    await tester.pumpWidget(GetMaterialApp(
      translations: TranslationLibrary(),
      locale: TranslationLibrary.fallbackLocale,
      fallbackLocale: TranslationLibrary.fallbackLocale,
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Get.dialog(StockExtLinkPickerDialog(
              initialOrder: StockExtLinks.orderedIds(),
              initialSelected: StockExtLinks.selectedIds().toSet(),
              onPreview: (_) {},
            )),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('新增弹窗校验网址并显示股票代码占位符说明', (tester) async {
    await pumpPicker(tester);
    await tester.tap(find.byKey(const Key('stock_ext_link_add')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('stock_ext_link_help')));
    await tester.pumpAndSettle();
    expect(find.textContaining('https://example.com/quote?code=xxxxxx'),
        findsOneWidget);
    expect(find.textContaining('300848'), findsOneWidget);
    expect(find.textContaining('StockNotesBridge.openStock'), findsNothing);
    await tester.tap(find.text('知道了'));
    await tester.pumpAndSettle();

    await tester.enterText(
        find.byKey(const Key('stock_ext_link_title_field')), '我的链接');
    await tester.enterText(
        find.byKey(const Key('stock_ext_link_url_field')), '/relative');
    await tester.tap(find.text('确认'));
    await tester.pumpAndSettle();
    expect(find.text('请输入有效的 http 或 https 地址'), findsOneWidget);
    expect(StockExtLinks.all.where((link) => link.isCustom), isEmpty);
  });

  testWidgets('重复内置网址也允许新增', (tester) async {
    await pumpPicker(tester);
    await tester.tap(find.byKey(const Key('stock_ext_link_add')));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const Key('stock_ext_link_title_field')), '重复链接');
    await tester.enterText(
      find.byKey(const Key('stock_ext_link_url_field')),
      'https://bowerbird.10jqka.com.cn/thslc/editor/view/433f6d9Ac0?code=xxxxxx',
    );
    await tester.tap(find.text('确认'));
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    expect(find.text('重复链接'), findsOneWidget);
    expect(StockExtLinks.all.where((link) => link.isCustom), hasLength(1));
  });

  testWidgets('新增后自动勾选，返回选择弹窗且确认保存', (tester) async {
    await pumpPicker(tester);
    await tester.tap(find.byKey(const Key('stock_ext_link_add')));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const Key('stock_ext_link_title_field')), '我的链接');
    await tester.enterText(find.byKey(const Key('stock_ext_link_url_field')),
        'https://example.com/quote?code=xxxxxx');
    await tester.tap(find.text('确认'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ReorderableListView), const Offset(0, -1000));
    await tester.pumpAndSettle();
    expect(find.text('我的链接'), findsOneWidget);
    final link = StockExtLinks.all.singleWhere((item) => item.isCustom);
    expect(StockExtLinks.selectedIds(), contains(link.id));
    final row =
        find.ancestor(of: find.text('我的链接'), matching: find.byType(Row));
    final checkbox =
        find.descendant(of: row.first, matching: find.byType(Checkbox));
    expect(tester.widget<Checkbox>(checkbox).value, isTrue);
    expect(find.byType(Slidable), findsOneWidget);
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();
    expect(find.text('选择关联链接'), findsNothing);
  });

  testWidgets('自定义链接左滑删除需确认，内置链接没有滑动删除', (tester) async {
    final link = StockExtLinks.addCustom('待删除', 'https://example.com')!;
    await pumpPicker(tester);
    await tester.drag(find.byType(ReorderableListView), const Offset(0, -1000));
    await tester.pumpAndSettle();
    expect(find.byType(Slidable), findsOneWidget);

    await tester.drag(find.byType(Slidable), const Offset(-500, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('删除'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(StockExtLinks.byId(link.id), isNotNull);

    await tester.drag(find.byType(Slidable), const Offset(-500, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('删除'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, '删除'));
    await tester.pumpAndSettle();
    expect(StockExtLinks.byId(link.id), isNull);
    expect(find.text('待删除'), findsNothing);
  });
}
