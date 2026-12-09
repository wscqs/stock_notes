# Stock Custom Related Links Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add persistent custom related links to the stock editor picker, including the ballot-style integration help and confirmed deletion.

**Architecture:** Keep built-in `StockExtLink` definitions immutable and merge cache-backed custom definitions into the existing ordering and selection model. Extend the existing picker dialog and webview factory rather than introducing another storage or navigation path.

**Tech Stack:** Flutter, GetX, flutter_slidable, QsCache/Hive, flutter_test.

**Spec:** `docs/superpowers/specs/2026-12-09-stock-custom-ext-links-design.md`

## Global Constraints
- Built-in items cannot be deleted; canceling their checkbox remains the way to hide them.
- Custom URLs require a nonempty host and `http` or `https`; `xxxxxx` is replaced by the six-digit A-share code.
- Reuse the ballot integration instructions and the existing selection/order caches; no SQLite changes.

## Review Focus
- Cached malformed entries and missing/duplicate ids: ignore invalid entries and keep ids unique (Task 1 malformed-cache test).
- URLs without a placeholder: open unchanged (Task 1 resource-building test).
- Deletion: remove custom order/selection references so deleted items do not return (Task 1 deletion test).
- Nested picker/add/help/delete dialogs: return to the picker with unsaved checkbox/order state intact (Task 2 widget test).
- Disposing text controllers while a dialog route is animating: defer disposal until after the dialog await (Task 2 add-dialog test).

---

### Task 1: Persistent custom link model

**Files:**
- Modify: `lib/common/web/stock_ext_links.dart`
- Test: `test/stock_ext_links_test.dart`

**Interfaces:**
- Produces: `StockExtLink.isCustom`, `StockExtLinks.addCustom(String title, String url) -> StockExtLink?`, `StockExtLinks.deleteCustom(String id) -> bool`, and existing `all`/`byId`/`orderedIds` APIs returning merged definitions.
- Retains: `buildLoadResource(StockExtLink link, String stockCode, {String? stockCodeName}) -> Future<String?>`.

- [ ] **Step 1: Write failing model tests** using a temporary Hive cache initialized per test: valid custom items appear in `all`/`orderedIds`/`selectedIds`; empty titles, relative URLs, non-http URLs and duplicate normalized URLs return null; fixed URLs load unchanged and `xxxxxx` is replaced; deletion removes the item and its order/selection references; malformed cached maps are ignored.
- [ ] **Step 2: Run** `flutter test test/stock_ext_links_test.dart`; expect compile failures for the new API.
- [ ] **Step 3: Implement** custom JSON cache entries (`id`, `title`, `url`), generated unique ids, `isCustom`, add/delete methods, merged lookup/order/selection, and deletion cleanup without changing built-in definitions.
- [ ] **Step 4: Run** `flutter test test/stock_ext_links_test.dart`; expect PASS.

### Task 2: Picker UI and stock-code web integration

**Files:**
- Modify: `lib/app/modules/stockedit/controllers/stockedit_controller.dart`
- Modify: `lib/app/modules/stockedit/views/stockedit_view.dart` only if webview construction needs matching reuse
- Modify: `lib/app/modules/ballot/views/ballot_view.dart` only to extract/reuse shared integration help if needed
- Test: `test/stockedit_ext_link_picker_test.dart`

**Interfaces:**
- Consumes: Task 1 custom model methods and ballot's existing integration copy.
- Produces: picker title-row add action, title/URL add dialog with help action, custom-row swipe deletion, and webview opening for custom links with the stock bridge.

- [ ] **Step 1: Write failing widget tests** for add-dialog validation/help, successful add appearing checked, fixed URL persistence, canceling delete, and confirmed delete. Seed the controller/cache rather than opening a real webview.
- [ ] **Step 2: Run** `flutter test test/stockedit_ext_link_picker_test.dart`; expect failures for missing add/delete controls.
- [ ] **Step 3: Implement** the title row and dialogs, deferred text-controller disposal, Slidable only for custom rows, and immediate picker refresh. Share the ballot bridge/help implementation where practical and ensure custom links use the same `WebViewPage` handlers.
- [ ] **Step 4: Run** `flutter test test/stockedit_ext_link_picker_test.dart test/ballot_custom_web_view_test.dart test/stock_ext_links_test.dart`; expect PASS.
- [ ] **Step 5: Run** `dart format` on touched Dart files and `flutter analyze` on those files; expect no new issues.
