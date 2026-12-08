import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../utils/qs_cache.dart';
import '../../base/base_controller.dart';

class BallotController extends BaseController {
  BallotController() : this.withCache();

  static const customItemsCacheKey = 'ballot_custom_web_items';
  final List<dynamic> Function() cacheReader;
  final void Function(List<Map<String, String>> items) cacheWriter;

  BallotController.withCache({
    List<dynamic> Function()? cacheReader,
    void Function(List<Map<String, String>> items)? cacheWriter,
  })  : cacheReader = cacheReader ??
            (() => QsCache.get<List<dynamic>>(customItemsCacheKey) ?? const []),
        cacheWriter = cacheWriter ??
            ((items) => QsCache.set(customItemsCacheKey, items)) {
    items.addAll(_readCustomItems());
  }

  /// 选票清单项
  final items = <BallotItem>[
    BallotItem(
      title: '市场概况',
      icon: Remix.line_chart_line,
      url: 'assets/html/market_overview.html',
      isLocalAsset: true,
    ),
    BallotItem(
      title: '龙头挖掘',
      icon: Remix.search_eye_line,
      url: 'https://longtou-waji.app.workbuddy.host/?sharecode=DI5VYRA25N',
    ),
    BallotItem(
      title: '涨停复盘',
      icon: Remix.stock_line,
      url: 'assets/html/limit_up_review.html',
      isLocalAsset: true,
    ),
    BallotItem(
      title: '最新主题',
      icon: Remix.fire_line,
      url: 'https://latest-theme.app.workbuddy.host/?sharecode=M25PNRLUQH',
    ),
    BallotItem(
      title: '量化分析',
      icon: Remix.bar_chart_2_line,
      url:
          'https://stock-quant-dashboard-45464.app.workbuddy.host/?sharecode=4BXKJH355B',
    ),
    BallotItem(
      title: '今天炒什么',
      icon: Remix.calendar_event_line,
      url: 'https://ths-today.app.workbuddy.host/?sharecode=NOF5SC6TMB',
    ),
  ].obs;

  List<BallotItem> _readCustomItems() {
    final cached = cacheReader();
    return cached
        .whereType<Map>()
        .map((entry) {
          final title = entry['title']?.toString().trim() ?? '';
          final url = entry['url']?.toString().trim() ?? '';
          if (title.isEmpty || !_isValidWebUrl(url)) return null;
          return BallotItem(
            title: title,
            url: url,
            icon: Remix.link,
            isCustom: true,
          );
        })
        .whereType<BallotItem>()
        .toList();
  }

  bool addCustomItem(String title, String url) {
    title = title.trim();
    url = url.trim();
    if (title.isEmpty || !_isValidWebUrl(url)) return false;
    items.add(BallotItem(
      title: title,
      url: url,
      icon: Remix.link,
      isCustom: true,
    ));
    _saveCustomItems();
    return true;
  }

  bool deleteCustomItem(BallotItem item) {
    if (!item.isCustom || !items.remove(item)) return false;
    _saveCustomItems();
    return true;
  }

  void _saveCustomItems() {
    cacheWriter(items
        .where((item) => item.isCustom)
        .map((item) => item.toJson())
        .toList());
  }

  static bool _isValidWebUrl(String value) {
    final uri = Uri.tryParse(value);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }
}

class BallotItem {
  final String title;
  final String url;
  final IconData icon;
  final bool isLocalAsset;
  final bool isCustom;

  BallotItem(
      {required this.title,
      required this.url,
      required this.icon,
      this.isLocalAsset = false,
      this.isCustom = false});

  Map<String, String> toJson() => {'title': title, 'url': url};
}
