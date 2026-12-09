import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:get/get.dart';
import 'package:remixicon/remixicon.dart';
import 'package:stock_notes/common/langs/text_key.dart';
import 'package:stock_notes/common/web/stock_ext_links.dart';

/// 关联链接的勾选、排序与自定义项管理。
class StockExtLinkPickerDialog extends StatefulWidget {
  const StockExtLinkPickerDialog({
    super.key,
    required this.initialOrder,
    required this.initialSelected,
    required this.onPreview,
    this.onSelectionChanged,
  });

  final List<String> initialOrder;
  final Set<String> initialSelected;
  final ValueChanged<StockExtLink> onPreview;
  final ValueChanged<List<String>>? onSelectionChanged;

  @override
  State<StockExtLinkPickerDialog> createState() =>
      _StockExtLinkPickerDialogState();
}

class _StockExtLinkPickerDialogState extends State<StockExtLinkPickerDialog> {
  late final List<String> _order = widget.initialOrder.toList();
  late final Set<String> _selected = widget.initialSelected.toSet();

  void _toggle(String id) {
    setState(() {
      if (!_selected.add(id)) _selected.remove(id);
    });
  }

  Future<void> _addCustom() async {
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
                  key: const Key('stock_ext_link_title_field'),
                  controller: titleController,
                  autofocus: true,
                  decoration: InputDecoration(labelText: TextKey.biaoti.tr),
                ),
                TextField(
                  key: const Key('stock_ext_link_url_field'),
                  controller: urlController,
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(
                    labelText: TextKey.wangyedizhi.tr,
                    hintText: 'https://example.com?code=xxxxxx',
                    suffixIcon: IconButton(
                      key: const Key('stock_ext_link_help'),
                      tooltip: TextKey.jierushuoming.tr,
                      icon: const Icon(Icons.help_outline),
                      onPressed: _showLinkTemplateHelp,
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
        TextButton(onPressed: Get.back, child: Text(TextKey.quxiao.tr)),
        TextButton(
          onPressed: () {
            final title = titleController.text.trim();
            if (title.isEmpty) {
              error.value = TextKey.qingshurubiaoti.tr;
              return;
            }
            final link =
                StockExtLinks.addCustom(title, urlController.text.trim());
            if (link == null) {
              error.value = TextKey.wangyedizhicuowu.tr;
              return;
            }
            setState(() {
              _order.add(link.id);
              _selected.add(link.id);
            });
            widget.onSelectionChanged?.call(StockExtLinks.selectedIds());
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

  Future<void> _confirmDelete(StockExtLink link) async {
    final confirmed = await Get.dialog<bool>(AlertDialog(
      title: Text(TextKey.querenshanchu.tr),
      content: Text(link.title),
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
    if (confirmed != true || !mounted) return;
    if (StockExtLinks.deleteCustom(link.id)) {
      setState(() {
        _order.remove(link.id);
        _selected.remove(link.id);
      });
      widget.onSelectionChanged?.call(StockExtLinks.selectedIds());
    }
  }

  Widget _buildCell(String id, int index) {
    final link = StockExtLinks.byId(id);
    if (link == null) return SizedBox.shrink(key: ValueKey(id));
    final checked = _selected.contains(id);
    final row = Row(
      children: [
        Checkbox(value: checked, onChanged: (_) => _toggle(id)),
        Icon(link.icon, size: 18),
        const SizedBox(width: 8),
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _toggle(id),
            child: Text(link.title, overflow: TextOverflow.ellipsis),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.visibility_outlined),
          tooltip: link.title,
          onPressed: () => widget.onPreview(link),
        ),
        ReorderableDragStartListener(
          index: index,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(
              RemixIcons.drag_move_2_line,
              size: 20,
              color: Get.theme.hintColor,
            ),
          ),
        ),
      ],
    );
    if (!link.isCustom) return KeyedSubtree(key: ValueKey(id), child: row);
    return Slidable(
      key: ValueKey(id),
      endActionPane: ActionPane(
        motion: const DrawerMotion(),
        children: [
          SlidableAction(
            onPressed: (_) => _confirmDelete(link),
            backgroundColor: Get.theme.colorScheme.error,
            foregroundColor: Get.theme.colorScheme.onError,
            icon: Icons.delete,
            label: TextKey.delete.tr,
          ),
        ],
      ),
      child: row,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          Expanded(
            child: Text(
              TextKey.xuanzeguanlianlianjie.tr,
              style: const TextStyle(fontSize: 20),
            ),
          ),
          IconButton(
            key: const Key('stock_ext_link_add'),
            tooltip: TextKey.xinzengwangye.tr,
            onPressed: _addCustom,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: ReorderableListView(
          shrinkWrap: true,
          buildDefaultDragHandles: false,
          onReorder: (oldIndex, newIndex) {
            setState(() {
              if (newIndex > oldIndex) newIndex--;
              _order.insert(newIndex, _order.removeAt(oldIndex));
            });
          },
          children: [
            for (var i = 0; i < _order.length; i++) _buildCell(_order[i], i),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: Get.back, child: Text(TextKey.quxiao.tr)),
        TextButton(
          onPressed: () {
            StockExtLinks.saveOrderedIds(_order);
            final ordered = _order.where(_selected.contains).toList();
            StockExtLinks.saveSelectedIds(ordered);
            widget.onSelectionChanged?.call(ordered);
            Get.back();
          },
          child: Text(TextKey.queding.tr),
        ),
      ],
    );
  }
}

void _showLinkTemplateHelp() {
  Get.dialog<void>(AlertDialog(
    title: Text(TextKey.jierushuoming.tr),
    content: SingleChildScrollView(
      child: SelectableText(TextKey.gupiaolianjietishi.tr),
    ),
    actions: [
      TextButton(onPressed: Get.back, child: Text(TextKey.zhidao.tr)),
    ],
  ));
}
