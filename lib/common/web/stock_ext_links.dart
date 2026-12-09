import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart' show IconData;
import 'package:remixicon/remixicon.dart';
import 'package:stock_notes/utils/qs_cache.dart';

/// 股票详情页可配置外链定义
class StockExtLink {
  const StockExtLink({
    required this.id,
    required this.title,
    required this.urlTemplate,
    required this.icon,
    this.isLocalAsset = false,
    this.startCss,
    this.useMarketPrefix = false,
    this.useMarketPrefixLower = false,
    this.useMarketSuffix = false,
    this.isCustom = false,
  });

  /// 唯一标识，用于勾选存储
  final String id;

  /// 固定中文标题（如 k线百），不走 i18n
  final String title;

  /// 选择弹窗 cell 左侧图标
  final IconData icon;

  /// 是否用户新增，可删除
  final bool isCustom;

  /// URL 模板（含 xxxxxx 占位符）或本地 asset 路径
  final String urlTemplate;

  /// 是否本地 html asset（assets/html/ 下）
  final bool isLocalAsset;

  /// 非本地链接时注入的"文档起始"CSS（给网页补 App 内嵌样式，如抵消 safe-area-inset-top 留白）
  final String? startCss;

  /// true 时 xxxxxx 替换为「市场大写前缀+6位数字」（如 SZ300848），否则替换为 6 位数字
  final bool useMarketPrefix;

  /// true 时 xxxxxx 替换为「市场小写前缀+6位数字」（如 sz300848）
  final bool useMarketPrefixLower;

  /// true 时 xxxxxx 替换为「6位数字.市场大写后缀」（如 300848.SZ）
  final bool useMarketSuffix;
}

class StockExtLinks {
  StockExtLinks._();

  static const _cacheKey = 'stock_ext_link_selection';
  static const _cacheOrderKey = 'stock_ext_link_order';
  static const _customCacheKey = 'stock_ext_link_custom_items';
  static const _placeholder = 'xxxxxx';

  static const List<StockExtLink> _builtIns = [
    StockExtLink(
      id: 'kline_baidu',
      title: 'k线百',
      icon: RemixIcons.line_chart_line,
      urlTemplate:
          'https://pqa9p2.smartapps.baidu.com/pages/quote/quote?market=ab&type=stock&code=xxxxxx',
    ),
    StockExtLink(
      id: 'jiankuan',
      title: '简况',
      icon: RemixIcons.article_line,
      urlTemplate: 'assets/html/jiankuan.html',
      isLocalAsset: true,
    ),
    StockExtLink(
      id: 'saolei_ths',
      title: '扫雷同',
      icon: RemixIcons.shield_check_line,
      urlTemplate:
          'https://bowerbird.10jqka.com.cn/thslc/editor/view/433f6d9Ac0?code=xxxxxx',
    ),
    StockExtLink(
      id: 'saolei_essence',
      title: '扫雷安',
      icon: RemixIcons.radar_line,
      urlTemplate:
          'https://static.essence.com.cn/zixun/sweep-car/index.html#/pages/sweepDetails/index?StockCode=xxxxxx',
    ),
    StockExtLink(
      id: 'gainian_ths',
      title: '概念同',
      icon: RemixIcons.bubble_chart_line,
      urlTemplate: 'assets/html/gainiantong.html',
      isLocalAsset: true,
    ),
    StockExtLink(
      id: 'zixun_ths',
      title: '资讯同',
      icon: RemixIcons.newspaper_line,
      urlTemplate: 'assets/html/zixuntong.html',
      isLocalAsset: true,
    ),
    StockExtLink(
      id: 'zhangdiezong_tl',
      title: '涨跌同',
      icon: RemixIcons.stock_line,
      urlTemplate:
          'https://stock-move-timeline.app.workbuddy.host/?sharecode=A57QFCJEKM&code=xxxxxx',
    ),
    StockExtLink(
      id: 'dashi_em',
      title: '大事东',
      icon: RemixIcons.calendar_event_line,
      urlTemplate:
          'https://emh5.eastmoney.com/html/detail.html?fc=xxxxxx#/gsds',
      useMarketPrefix: true,
    ),
    StockExtLink(
      id: 'fenxi_stockstar',
      title: '分析研',
      icon: RemixIcons.file_chart_line,
      urlTemplate:
          'https://tool.stockstar.com/search/stock/stockanalyse/xxxxxx',
    ),
    StockExtLink(
      id: 'zongping_ths',
      title: '综评同',
      icon: RemixIcons.award_line,
      urlTemplate:
          'https://vaserviece.10jqka.com.cn/advancediagnosestock/html/xxxxxx/index.html',
    ),
    StockExtLink(
      id: 'zongping_em',
      title: '综评东',
      icon: RemixIcons.award_line,
      urlTemplate:
          'https://emrnweb.eastmoney.com/znzg/stockDiagnosis?stockCode=xxxxxx',
      useMarketSuffix: true,
    ),
    StockExtLink(
      id: 'zongping_sina',
      title: '综评新',
      icon: RemixIcons.award_line,
      urlTemplate:
          'https://finance.sina.cn/app/zg_detail_2023.shtml?symbol=xxxxxx&isBlackTheme=1',
      useMarketPrefixLower: true,
    ),
    StockExtLink(
      id: 'caiwu_ths',
      title: '财务同',
      icon: RemixIcons.money_cny_circle_line,
      urlTemplate:
          'https://basic.10jqka.com.cn/astockph/briefinfo/financen.html?code=xxxxxx',
    ),
  ];

  /// 内置项保持静态；自定义项从本地缓存读取后合并。
  static List<StockExtLink> get all => [..._builtIns, ..._customLinks()];

  static List<StockExtLink> _customLinks() {
    final cached = QsCache.get<List<dynamic>>(_customCacheKey) ?? const [];
    final ids = <String>{};
    return cached
        .whereType<Map>()
        .map((entry) {
          final id = entry['id']?.toString().trim() ?? '';
          final title = entry['title']?.toString().trim() ?? '';
          final url = entry['url']?.toString().trim() ?? '';
          if (id.isEmpty ||
              title.isEmpty ||
              !_isValidUrl(url) ||
              !ids.add(id)) {
            return null;
          }
          return StockExtLink(
            id: id,
            title: title,
            urlTemplate: url,
            icon: RemixIcons.global_line,
            isCustom: true,
          );
        })
        .whereType<StockExtLink>()
        .toList();
  }

  static bool _isValidUrl(String url) {
    final uri = Uri.tryParse(url);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  /// 新增后立即追加到排序并勾选；标题为空或网址非法时返回 null；允许重复地址。
  static StockExtLink? addCustom(String title, String url) {
    title = title.trim();
    url = url.trim();
    if (title.isEmpty || !_isValidUrl(url)) return null;
    final custom = _customLinks();
    final usedIds = all.map((link) => link.id).toSet();
    var id = 'custom_${DateTime.now().microsecondsSinceEpoch}';
    while (usedIds.contains(id)) {
      id = '${id}_1';
    }
    final link = StockExtLink(
      id: id,
      title: title,
      urlTemplate: url,
      icon: RemixIcons.global_line,
      isCustom: true,
    );
    custom.add(link);
    _saveCustomLinks(custom);
    saveOrderedIds([...orderedIds(), id]);
    saveSelectedIds([...selectedIds(), id]);
    return link;
  }

  static bool deleteCustom(String id) {
    final custom = _customLinks();
    final next = custom.where((link) => link.id != id).toList();
    if (next.length == custom.length) return false;
    _saveCustomLinks(next);
    saveOrderedIds(orderedIds().where((item) => item != id).toList());
    saveSelectedIds(selectedIds().where((item) => item != id).toList());
    return true;
  }

  static void _saveCustomLinks(List<StockExtLink> links) {
    QsCache.set(
        _customCacheKey,
        links
            .map((link) => {
                  'id': link.id,
                  'title': link.title,
                  'url': link.urlTemplate,
                })
            .toList());
  }

  static const List<String> defaultSelectedIds = [
    'kline_baidu',
    'jiankuan',
    'saolei_ths'
  ];

  /// 全部链接 id 的显示顺序（含未勾选）；无缓存时按 [all] 定义顺序。
  /// 缓存中的未知 id 会被剔除，[all] 中新增 id 追加到末尾。
  static List<String> orderedIds() {
    final allIds = all.map((l) => l.id).toList();
    final cached = QsCache.get(_cacheOrderKey);
    if (cached is! List) return allIds;
    final known = allIds.toSet();
    final result =
        cached.map((e) => e.toString()).where(known.contains).toList();
    result.addAll(allIds.where((id) => !result.contains(id)));
    return result;
  }

  static void saveOrderedIds(List<String> ids) {
    QsCache.set(_cacheOrderKey, ids);
  }

  /// 按 id 查找链接定义；未命中返回 null
  static StockExtLink? byId(String id) {
    for (final link in all) {
      if (link.id == id) return link;
    }
    return null;
  }

  /// 读取勾选的链接 id；无缓存或缓存损坏时返回默认勾选。
  /// 返回值按用户自定义顺序（[orderedIds]）排列。
  static List<String> selectedIds() {
    final cached = QsCache.get(_cacheKey);
    if (cached is! List) {
      final defaults = defaultSelectedIds.toSet();
      return orderedIds().where(defaults.contains).toList();
    }
    final ids = cached.map((e) => e.toString()).toSet();
    return orderedIds().where(ids.contains).toList();
  }

  static void saveSelectedIds(List<String> ids) {
    QsCache.set(_cacheKey, ids);
  }

  /// A 股判断：sh/sz/bj 开头且非 sh5xxxxx、sz1xxxxx（基金）
  static bool isAStock(String code) {
    return (code.startsWith('sh') ||
            code.startsWith('sz') ||
            code.startsWith('bj')) &&
        !code.startsWith('sh5') &&
        !code.startsWith('sz1');
  }

  /// 构建跳转目标：URL 类型返回替换后的 url；本地 asset 返回注入股票代码后的 html 字符串。
  /// 非 A 股返回 null。
  /// [stockCodeName] 可选股票名称，仅本地 asset 页用来跳过名称反查
  static Future<String?> buildLoadResource(StockExtLink link, String stockCode,
      {String? stockCodeName}) async {
    if (!isAStock(stockCode)) return null;
    final number = stockCode.substring(2);
    if (link.isLocalAsset) {
      final html = await rootBundle.loadString(link.urlTemplate);
      return _injectStockCode(html, number, stockCodeName ?? '');
    }
    final replacement = link.useMarketPrefix
        ? '${stockCode.substring(0, 2).toUpperCase()}$number'
        : link.useMarketPrefixLower
            ? '${stockCode.substring(0, 2).toLowerCase()}$number'
            : link.useMarketSuffix
                ? '$number.${stockCode.substring(0, 2).toUpperCase()}'
                : number;
    return link.urlTemplate.replaceAll(_placeholder, replacement);
  }

  /// 在 `<head>` 后注入 window.APP_STOCK_CODE / window.APP_STOCK_NAME；无 `<head>` 时前置到文档开头
  static String _injectStockCode(String html, String number, String name) {
    final safeName = name.replaceAll('"', '');
    final injected =
        '<script>window.APP_STOCK_CODE="$number";window.APP_STOCK_NAME="$safeName";</script>';
    if (html.contains('<head>')) {
      return html.replaceFirst('<head>', '<head>\n$injected');
    }
    return '$injected\n$html';
  }
}
