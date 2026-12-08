import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('limit-up review uses the reachable Xuangubao API endpoint', () {
    final html = File('assets/html/limit_up_review.html').readAsStringSync();
    final match = RegExp(r"var POOL_API = '([^']+)';").firstMatch(html);
    expect(match, isNotNull);
    expect(
      match![1],
      'https://flash-api.xuangubao.cn/api/pool/detail?pool_name=',
    );
  });
}
