import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:get/get.dart';

import '../../../../common/langs/text_key.dart';
import '../../../../common/web/stock_web_bridge.dart';
import '../controllers/ballot_controller.dart';
import '../../../../common/web/webview_widget.dart';

class BallotView extends GetView<BallotController> {
  const BallotView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(TextKey.xuanpiao.tr),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: TextKey.xinzengwangye.tr,
            icon: const Icon(Icons.add),
            onPressed: _showAddDialog,
          ),
        ],
      ),
      body: Obx(() {
        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: controller.items.length,
          separatorBuilder: (_, __) => Divider(
            height: 1,
            thickness: 0.5,
            indent: 16,
            endIndent: 16,
            color: Get.theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
          ),
          itemBuilder: (context, index) {
            final item = controller.items[index];
            final tile = ListTile(
              leading: Icon(
                item.icon,
                color: Get.theme.colorScheme.primary,
              ),
              title: Text(
                item.title,
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              trailing: Icon(
                Icons.chevron_right,
                color: Get.theme.colorScheme.onSurfaceVariant,
              ),
              onTap: () => _openWeb(item),
            );
            if (!item.isCustom) return tile;
            return Slidable(
              key: ValueKey('ballot-custom-${item.url}'),
              endActionPane: ActionPane(
                motion: const DrawerMotion(),
                children: [
                  SlidableAction(
                    onPressed: (_) => _confirmDelete(item),
                    backgroundColor: Get.theme.colorScheme.error,
                    foregroundColor: Get.theme.colorScheme.onError,
                    icon: Icons.delete,
                    label: TextKey.delete.tr,
                  ),
                ],
              ),
              child: tile,
            );
          },
        );
      }),
    );
  }

  Future<void> _showAddDialog() async {
    final titleController = TextEditingController();
    final urlController = TextEditingController();
    final error = ''.obs;
    await Get.dialog<void>(AlertDialog(
      title: Text(TextKey.xinzengwangye.tr),
      content: SingleChildScrollView(
        child: Obx(() => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  key: const Key('ballot_title_field'),
                  controller: titleController,
                  autofocus: true,
                  decoration: InputDecoration(labelText: TextKey.biaoti.tr),
                ),
                TextField(
                  key: const Key('ballot_url_field'),
                  controller: urlController,
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(
                    labelText: TextKey.wangyedizhi.tr,
                    hintText: 'https://example.com',
                    suffixIcon: IconButton(
                      key: const Key('ballot_bridge_help'),
                      tooltip: TextKey.jierushuoming.tr,
                      icon: const Icon(Icons.help_outline),
                      onPressed: _showBridgeHelp,
                    ),
                  ),
                ),
                if (error.value.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      error.value,
                      style: TextStyle(color: Get.theme.colorScheme.error),
                    ),
                  ),
              ],
            )),
      ),
      actions: [
        TextButton(
          onPressed: Get.back,
          child: Text(TextKey.quxiao.tr),
        ),
        TextButton(
          onPressed: () {
            final title = titleController.text.trim();
            final url = urlController.text.trim();
            if (title.isEmpty) {
              error.value = TextKey.qingshurubiaoti.tr;
              return;
            }
            if (!controller.addCustomItem(title, url)) {
              error.value = TextKey.wangyedizhicuowu.tr;
              return;
            }
            Get.back();
          },
          child: Text(TextKey.queren.tr),
        ),
      ],
    ));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      titleController.dispose();
      urlController.dispose();
    });
  }

  void _showBridgeHelp() {
    Get.dialog<void>(AlertDialog(
      title: Text(TextKey.jierushuoming.tr),
      content: SingleChildScrollView(
        child: SelectableText(TextKey.jierutishi.tr),
      ),
      actions: [
        TextButton(onPressed: Get.back, child: Text(TextKey.zhidao.tr)),
      ],
    ));
  }

  Future<void> _confirmDelete(BallotItem item) async {
    final confirmed = await Get.dialog<bool>(AlertDialog(
      title: Text(TextKey.querenshanchu.tr),
      content: Text(item.title),
      actions: [
        TextButton(
          onPressed: () => Get.back(result: false),
          child: Text(TextKey.quxiao.tr),
        ),
        TextButton(
          onPressed: () => Get.back(result: true),
          child: Text(TextKey.delete.tr),
        ),
      ],
    ));
    if (confirmed == true) controller.deleteCustomItem(item);
  }

  Future<void> _openWeb(BallotItem item) async {
    final resource =
        item.isLocalAsset ? await rootBundle.loadString(item.url) : item.url;
    Get.to(() => buildStockBridgeWebView(
          webViewType:
              item.isLocalAsset ? WebViewType.HTMLTEXT : WebViewType.URL,
          loadResource: resource,
          title: item.title,
        ));
  }
}
