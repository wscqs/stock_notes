import 'dart:convert';

import 'package:get/get.dart';
import 'package:stock_notes/app/routes/app_pages.dart';
import 'package:stock_notes/common/database/DatabaseManager.dart';
import 'package:stock_notes/common/web/stock_note_web_link.dart';
import 'package:stock_notes/common/web/webview_page.dart';
import 'package:stock_notes/common/web/webview_widget.dart';
import 'package:zikzak_inappwebview/zikzak_inappwebview.dart';

const stockNotesBridgeScript = '''
  (function () {
    if (window.StockNotesBridge) return;
    var pending = [];
    window.StockNotesBridge = {
      openStock: function (json) {
        pending.push(String(json));
        flush();
      }
    };
    function flush() {
      if (window.zikzak_inappwebview && window.zikzak_inappwebview.callHandler) {
        pending.splice(0).forEach(function (json) {
          window.zikzak_inappwebview.callHandler('openStock', json);
        });
      }
    }
    var timer = setInterval(flush, 200);
    setTimeout(function () { clearInterval(timer); }, 5000);
    flush();
  })();
''';

/// 自定义网页和选票网页共用同一套回跳股票编辑页能力。
WebViewPage buildStockBridgeWebView({
  required String loadResource,
  required String title,
  required WebViewType webViewType,
}) {
  return WebViewPage(
    loadResource: loadResource,
    webViewType: webViewType,
    title: title,
    userScripts: [
      UserScript(
        injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
        source: stockNotesBridgeScript,
      ),
    ],
    onWebViewCreated: (controller) {
      controller.addJavaScriptHandler(
        handlerName: 'openStock',
        callback: (args) {
          if (args.isNotEmpty && args.first != null) {
            openStockFromWeb(args.first.toString());
          }
        },
      );
    },
    shouldOverrideUrlLoading: (_, url) {
      if (url.scheme == 'stocknotes') {
        openStockFromWeb(
            jsonEncode({'code': url.queryParameters['code'] ?? ''}));
        return false;
      }
      final code = StockNoteWebLink.stockEditCode(url);
      if (code != null) {
        openStockFromWeb(jsonEncode({'code': code}));
        return false;
      }
      return true;
    },
  );
}

void openStockFromWeb(String jsonStr) {
  try {
    final map = jsonDecode(jsonStr) as Map<String, dynamic>;
    final code = map['code']?.toString() ?? '';
    if (code.isEmpty) return;
    final db = Get.find<DatabaseManager>().db;
    db.getStockItem(code).then((stock) {
      Get.toNamed(Routes.STOCKEDIT, arguments: stock ?? code);
    });
  } catch (_) {}
}
