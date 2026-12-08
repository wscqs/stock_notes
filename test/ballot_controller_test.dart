import 'package:flutter_test/flutter_test.dart';
import 'package:stock_notes/app/modules/ballot/controllers/ballot_controller.dart';

void main() {
  registerCustomBallotTests();

  test('market overview is the first ballot item and opens a local HTML asset',
      () {
    final controller = BallotController.withCache(cacheReader: () => const []);

    final marketOverview = controller.items.first;
    expect(marketOverview.title, '市场概况');
    expect(marketOverview.url, 'assets/html/market_overview.html');
    expect(marketOverview.isLocalAsset, isTrue);
  });

  test('latest theme is immediately above what is trending today', () {
    final controller = BallotController.withCache(cacheReader: () => const []);
    final titles = controller.items.map((item) => item.title).toList();
    final latestThemeIndex = titles.indexOf('最新主题');

    expect(latestThemeIndex, greaterThanOrEqualTo(0));
    expect(titles[latestThemeIndex + 1], '量化分析');
    expect(
      controller.items[latestThemeIndex].url,
      'https://latest-theme.app.workbuddy.host/?sharecode=M25PNRLUQH',
    );
    expect(controller.items[latestThemeIndex].isLocalAsset, isFalse);
  });

  test('quant analysis is above what is trending today and opens its webpage',
      () {
    final controller = BallotController.withCache(cacheReader: () => const []);
    final titles = controller.items.map((item) => item.title).toList();
    final quantAnalysis = controller.items[titles.indexOf('量化分析')];

    expect(quantAnalysis.title, '量化分析');
    expect(
      quantAnalysis.url,
      'https://stock-quant-dashboard-45464.app.workbuddy.host/?sharecode=4BXKJH355B',
    );
    expect(quantAnalysis.isLocalAsset, isFalse);
  });
}

void registerCustomBallotTests() {
  test('custom entries are trimmed, appended and restored from cache', () {
    final cache = <Map<String, String>>[];
    BallotController makeController() => BallotController.withCache(
          cacheReader: () => cache,
          cacheWriter: (items) {
            cache
              ..clear()
              ..addAll(items);
          },
        );
    final controller = makeController();
    final builtInCount = controller.items.length;

    expect(
        controller.addCustomItem(
            '  我的研报  ', '  https://example.com/research?code=600000  '),
        isTrue);
    expect(controller.items.length, builtInCount + 1);
    expect(controller.items.last.title, '我的研报');
    expect(
        controller.items.last.url, 'https://example.com/research?code=600000');
    expect(controller.items.last.isCustom, isTrue);
    expect(makeController().items.last.title, '我的研报');
  });

  test('invalid custom entries do not change the list', () {
    final controller = BallotController.withCache(cacheReader: () => const []);
    final count = controller.items.length;
    for (final value in [
      ['', 'https://example.com'],
      ['title', 'example.com'],
      ['title', 'javascript:alert(1)'],
      ['title', 'not a url'],
    ]) {
      expect(controller.addCustomItem(value[0], value[1]), isFalse);
    }
    expect(controller.items.length, count);
  });

  test('only custom entries can be deleted and deletion is persisted', () {
    final cache = <Map<String, String>>[];
    final controller = BallotController.withCache(
      cacheReader: () => cache,
      cacheWriter: (items) {
        cache
          ..clear()
          ..addAll(items);
      },
    );
    final builtIn = controller.items.first;
    expect(controller.deleteCustomItem(builtIn), isFalse);
    controller.addCustomItem('临时入口', 'https://example.com/temp');
    final custom = controller.items.last;
    expect(controller.deleteCustomItem(custom), isTrue);
    expect(controller.items.any((item) => item.url == custom.url), isFalse);
    expect(cache.any((item) => item['url'] == custom.url), isFalse);
  });
}
