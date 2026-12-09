import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:remixicon/remixicon.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stock_notes/common/web/stock_ext_links.dart';
import 'package:stock_notes/utils/qs_cache.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory cacheDir;

  setUpAll(() async {
    cacheDir = await Directory.systemTemp.createTemp('stock_ext_links_test');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => cacheDir.path,
    );
    SharedPreferences.setMockInitialValues({});
    await QsCache.preInit();
  });

  setUp(() async => Hive.box('qs_cache').clear());

  tearDownAll(() async {
    await Hive.close();
    await cacheDir.delete(recursive: true);
  });

  group('isAStock', () {
    test('A股返回true', () {
      expect(StockExtLinks.isAStock('sz300848'), isTrue);
      expect(StockExtLinks.isAStock('sh600519'), isTrue);
    });
    test('基金/港股/美股/空串返回false', () {
      expect(StockExtLinks.isAStock('sh510300'), isFalse);
      expect(StockExtLinks.isAStock('sz159915'), isFalse);
      expect(StockExtLinks.isAStock('hk00700'), isFalse);
      expect(StockExtLinks.isAStock('usAAPL'), isFalse);
      expect(StockExtLinks.isAStock(''), isFalse);
    });
  });

  group('buildLoadResource', () {
    test('URL类型替换6位数字代码', () async {
      final kline = StockExtLinks.all.firstWhere((l) => l.id == 'kline_baidu');
      final url = await StockExtLinks.buildLoadResource(kline, 'sz300848');
      expect(url,
          'https://pqa9p2.smartapps.baidu.com/pages/quote/quote?market=ab&type=stock&code=300848');
    });

    test('大事东使用市场大写前缀+代码', () async {
      final dashi = StockExtLinks.all.firstWhere((l) => l.id == 'dashi_em');
      expect(await StockExtLinks.buildLoadResource(dashi, 'sz300848'),
          contains('fc=SZ300848'));
      expect(await StockExtLinks.buildLoadResource(dashi, 'sh600519'),
          contains('fc=SH600519'));
    });

    test('扫雷安替换StockCode参数', () async {
      final link =
          StockExtLinks.all.firstWhere((l) => l.id == 'saolei_essence');
      final url = await StockExtLinks.buildLoadResource(link, 'sz300848');
      expect(url, contains('StockCode=300848'));
    });

    test('非A股返回null', () async {
      final kline = StockExtLinks.all.firstWhere((l) => l.id == 'kline_baidu');
      expect(await StockExtLinks.buildLoadResource(kline, 'hk00700'), isNull);
    });

    test('本地asset注入APP_STOCK_CODE', () async {
      final link = StockExtLinks.all.firstWhere((l) => l.id == 'gainian_ths');
      final html = await StockExtLinks.buildLoadResource(link, 'sz300848');
      expect(html, isNotNull);
      expect(html, contains('window.APP_STOCK_CODE="300848"'));
      expect(html, contains('fetchStockConcepts'));
    });

    test('综评同替换6位数字代码', () async {
      final link = StockExtLinks.all.firstWhere((l) => l.id == 'zongping_ths');
      final url = await StockExtLinks.buildLoadResource(link, 'sz300848');
      expect(url,
          'https://vaserviece.10jqka.com.cn/advancediagnosestock/html/300848/index.html');
    });

    test('综评东使用数字.市场大写后缀格式', () async {
      final link = StockExtLinks.all.firstWhere((l) => l.id == 'zongping_em');
      expect(await StockExtLinks.buildLoadResource(link, 'sz300848'),
          contains('stockCode=300848.SZ'));
      expect(await StockExtLinks.buildLoadResource(link, 'sh600519'),
          contains('stockCode=600519.SH'));
    });

    test('综评新使用市场小写前缀+代码', () async {
      final link = StockExtLinks.all.firstWhere((l) => l.id == 'zongping_sina');
      expect(await StockExtLinks.buildLoadResource(link, 'sz300848'),
          contains('symbol=sz300848'));
      expect(await StockExtLinks.buildLoadResource(link, 'sh600519'),
          contains('symbol=sh600519'));
    });

    test('财务同替换6位数字代码', () async {
      final link = StockExtLinks.all.firstWhere((l) => l.id == 'caiwu_ths');
      final url = await StockExtLinks.buildLoadResource(link, 'sz300848');
      expect(url,
          'https://basic.10jqka.com.cn/astockph/briefinfo/financen.html?code=300848');
    });
  });

  group('selectedIds', () {
    test('无缓存时返回默认勾选', () {
      // 测试环境 Hive box 未初始化，QsCache.get 返回 null → 默认值
      expect(StockExtLinks.selectedIds(),
          ['kline_baidu', 'jiankuan', 'saolei_ths']);
    });
    test('默认值按 all 顺序', () {
      final defaults = StockExtLinks.selectedIds();
      final order = StockExtLinks.all.map((l) => l.id).toList();
      expect(defaults, orderedEquals(order.where(defaults.contains)));
    });
  });

  group('custom links', () {
    test('新增后自动勾选、持久化并追加到排序末尾', () {
      final link = StockExtLinks.addCustom(
          '我的页面', 'https://example.com/quote?code=xxxxxx');

      expect(link, isNotNull);
      expect(link!.isCustom, isTrue);
      expect(link.icon, RemixIcons.global_line);
      expect(StockExtLinks.byId(link.id)?.title, '我的页面');
      expect(StockExtLinks.orderedIds().last, link.id);
      expect(StockExtLinks.selectedIds(), contains(link.id));
    });

    test('无效标题、网址不新增，重复网址允许添加', () {
      expect(StockExtLinks.addCustom('', 'https://example.com'), isNull);
      expect(StockExtLinks.addCustom('相对地址', '/stock'), isNull);
      expect(StockExtLinks.addCustom('本地文件', 'file:///tmp/a'), isNull);
      expect(
          StockExtLinks.addCustom('有效', ' https://example.com/a '), isNotNull);
      expect(StockExtLinks.addCustom('重复', 'https://example.com/a'), isNotNull);
      expect(StockExtLinks.all.where((link) => link.isCustom), hasLength(2));
    });

    test('自定义网址替换代码，无占位符时保持原网址', () async {
      final templated = StockExtLinks.addCustom(
          '模板', 'https://example.com/quote?code=xxxxxx')!;
      final fixed =
          StockExtLinks.addCustom('固定', 'https://example.com/dashboard')!;

      expect(await StockExtLinks.buildLoadResource(templated, 'sz300848'),
          'https://example.com/quote?code=300848');
      expect(await StockExtLinks.buildLoadResource(fixed, 'sz300848'),
          'https://example.com/dashboard');
    });

    test('删除自定义项同时清理排序和勾选，内置项不可删除', () {
      final link = StockExtLinks.addCustom('待删除', 'https://example.com/a')!;

      expect(StockExtLinks.deleteCustom('kline_baidu'), isFalse);
      expect(StockExtLinks.deleteCustom(link.id), isTrue);
      expect(StockExtLinks.byId(link.id), isNull);
      expect(StockExtLinks.orderedIds(), isNot(contains(link.id)));
      expect(StockExtLinks.selectedIds(), isNot(contains(link.id)));
      expect(StockExtLinks.deleteCustom(link.id), isFalse);
    });

    test('损坏缓存被忽略且合法自定义项可读取', () {
      QsCache.set('stock_ext_link_custom_items', [
        'bad',
        {'id': '', 'title': '', 'url': ''},
        {'id': 'bad', 'title': '错误', 'url': 'ftp://example.com/a'},
        {'id': 'custom-valid', 'title': '有效网页', 'url': 'https://example.com/a'},
      ]);

      expect(StockExtLinks.all.where((link) => link.isCustom).single.title,
          '有效网页');
    });
  });

  group('all', () {
    test('包含13个链接且id唯一', () {
      expect(StockExtLinks.all.length, 13);
      final ids = StockExtLinks.all.map((l) => l.id).toSet();
      expect(ids.length, 13);
    });
    test('顺序为k线百/简况/扫雷同/扫雷安/概念同/资讯同/涨跌同/大事东/分析研/综评同/综评东/综评新/财务同', () {
      expect(StockExtLinks.all.map((l) => l.id).toList(), [
        'kline_baidu',
        'jiankuan',
        'saolei_ths',
        'saolei_essence',
        'gainian_ths',
        'zixun_ths',
        'zhangdiezong_tl',
        'dashi_em',
        'fenxi_stockstar',
        'zongping_ths',
        'zongping_em',
        'zongping_sina',
        'caiwu_ths',
      ]);
    });
  });
}
