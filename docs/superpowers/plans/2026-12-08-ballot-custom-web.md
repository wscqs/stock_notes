# Ballot Custom Web Entries Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add persistent custom web entries, integration help, and confirmed swipe deletion to the ballot page.

**Architecture:** Keep built-in entries immutable and store custom entries as JSON maps through the existing Hive `QsCache`. `BallotController` owns loading, validation, adding and deletion; `BallotView` adds dialogs and Slidable behavior while retaining the existing WebView bridge.

**Tech Stack:** Flutter, Dart, GetX, Hive via QsCache, flutter_slidable, flutter_test.

**Spec:** `docs/superpowers/specs/2026-12-08-ballot-custom-web-design.md`

## Global Constraints
- Do not add dependencies or change the Drift schema.
- Preserve the six built-in entries and their ordering.
- Custom entries are appended and survive controller recreation.
- No git commits unless the user explicitly requests them.

## Review Focus
- Empty titles, surrounding whitespace, and non-http(s) or malformed URLs must not create entries.
- Missing or malformed cached values must leave built-ins usable; duplicate adds must not corrupt storage.
- A failed/deferred cache write must not falsely imply durable storage; use existing synchronous Hive cache semantics.
- Slidable dismissal must not remove an item before confirmation or leave a dismissed row after cancellation.
- Integration help must show the exact JSON/code fields accepted by the existing bridge.

### Task 1: Persistent custom-entry controller
**Files:**
- Modify: `lib/app/modules/ballot/controllers/ballot_controller.dart`
- Test: `test/ballot_controller_test.dart`

**Interfaces:**
- Produces: `BallotItem.isCustom`, `BallotItem.toJson()`, `BallotController.addCustomItem(String title, String url)`, `deleteCustomItem(BallotItem item)`, and cache key `ballot_custom_web_items`.
- Consumes: static `QsCache.get<List<dynamic>>` and `QsCache.set`.

- [ ] Write failing tests for built-in preservation, append order, cache restore, trimmed valid input, invalid input, custom-only deletion, and persistence after deletion.
- [ ] Run `flutter test test/ballot_controller_test.dart`; expect failures because the new API is absent.
- [ ] Implement JSON-safe custom items and synchronous cache load/save. Return success from add/delete and reject invalid input without mutating the list.
- [ ] Run the controller test and confirm PASS.

### Task 2: Add dialog, integration help and swipe deletion
**Files:**
- Modify: `lib/app/modules/ballot/views/ballot_view.dart`
- Modify: `lib/common/langs/text_key.dart`
- Test: `test/ballot_controller_test.dart`

**Interfaces:**
- Consumes the controller API from Task 1 and existing `_openWeb` / `_openStockDetail` behavior.

- [ ] Add static/widget assertions for an AppBar add action, integration-help affordance and Slidable usage; run the targeted test to establish failure where practical.
- [ ] Add localized labels, validation messages and bridge instructions in Chinese and English.
- [ ] Build the title/URL dialog with an info icon beside the URL field, show help in a dialog, and validate before closing. Wrap only custom rows in non-auto-dismiss Slidable delete actions with confirmation; use stable keys for observable list updates.
- [ ] Run `dart format` on modified Dart files, then `flutter test test/ballot_controller_test.dart`; expect PASS.

### Task 3: Final verification
**Files:** Verify all changes above.

- [ ] Run `flutter analyze` on changed Dart files and `flutter test test/ballot_controller_test.dart test/limit_up_review_data_test.dart`; record actual results.
- [ ] Review the diff for accidental built-in or bridge changes and report any unrun device-level UI verification.
