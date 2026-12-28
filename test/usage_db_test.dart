import 'dart:io';

import 'package:ai_usage_monitor/core/db/usage_db.dart';
import 'package:ai_usage_monitor/core/providers/provider_id.dart';
import 'package:ai_usage_monitor/core/usage/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' show sqfliteFfiInit, databaseFactoryFfi;

void main() {
  late Directory directory;
  late UsageDb foreground;
  UsageDb? worker;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('tokizel-db-test-');
    foreground = await UsageDb.open(path: '${directory.path}/usage.db');
    worker = await UsageDb.open(path: '${directory.path}/usage.db');
  });

  tearDown(() async {
    await worker?.close();
    await foreground.close();
    await directory.delete(recursive: true);
  });

  test('login can save metadata after a background job closes its connection', () async {
    await worker!.getMeta(ProviderId.claude);
    await worker!.close();
    worker = null;

    // onLoggedIn calls resetAuth after the official WebView reports success.
    await foreground.resetAuth(ProviderId.claude);
    final at = DateTime.utc(2026, 12, 12);
    await foreground.markAttempt(ProviderId.claude, at);
    await foreground.markSuccess(ProviderId.claude, at, 'Claude Max');
    final meta = await foreground.getMeta(ProviderId.claude);
    expect(meta.lastSuccessAt?.toUtc(), at);
    expect(meta.planLabel, 'Claude Max');
    expect(meta.loggedOut, false);
  });

  test('foreground and worker metadata writes preserve each other', () async {
    final at = DateTime.utc(2026, 12, 12);
    await Future.wait([
      foreground.resetAuth(ProviderId.claude),
      worker!.markAttempt(ProviderId.claude, at),
    ]);
    await foreground.markSuccess(ProviderId.claude, at, 'Claude Pro');
    await worker!.markAttempt(ProviderId.claude, at.add(const Duration(minutes: 1)));
    final meta = await foreground.getMeta(ProviderId.claude);
    expect(meta.planLabel, 'Claude Pro');
    expect(meta.lastSuccessAt?.toUtc(), at);
    expect(meta.lastAttemptAt?.toUtc(), at.add(const Duration(minutes: 1)));
  });

  UsageSnapshot weekly(DateTime at, double used, DateTime resetsAt) => UsageSnapshot(
        provider: ProviderId.claude,
        fetchedAt: at,
        windows: [
          UsageWindow(
            key: 'weekly',
            kind: WindowKind.weekly,
            usedPercent: used,
            resetsAt: resetsAt,
            length: const Duration(days: 7),
          ),
        ],
      );

  test('history returns one limit since a date, oldest first, with reset times', () async {
    final reset = DateTime.utc(2026, 12, 14);
    final t = DateTime.utc(2026, 12, 10, 9);
    await foreground.insertSnapshot(weekly(t.add(const Duration(hours: 2)), 30, reset));
    await foreground.insertSnapshot(weekly(t, 10, reset));
    await foreground.insertSnapshot(weekly(t.add(const Duration(hours: 1)), 20, reset));

    final all = await foreground.history(ProviderId.claude, 'weekly', t);
    expect(all.map((p) => p.usedPercent), [10, 20, 30]);
    expect(all.first.at.toUtc(), t);
    expect(all.first.resetsAt, reset);

    final later = await foreground.history(ProviderId.claude, 'weekly', t.add(const Duration(minutes: 30)));
    expect(later.map((p) => p.usedPercent), [20, 30]);
    expect(await foreground.history(ProviderId.claude, 'five_hour', t), isEmpty);
    expect(await foreground.history(ProviderId.chatgpt, 'weekly', t), isEmpty);
  });

  test('readings are kept for 35 days', () async {
    final now = DateTime.utc(2026, 12, 12);
    final reset = DateTime.utc(2026, 12, 14);
    await foreground.insertSnapshot(weekly(now.subtract(const Duration(days: 36)), 1, reset));
    await foreground.insertSnapshot(weekly(now.subtract(const Duration(days: 34)), 2, reset));
    await foreground.prune(now);

    final kept = await foreground.history(ProviderId.claude, 'weekly', DateTime.utc(2026));
    expect(kept.map((p) => p.usedPercent), [2]);
  });
}
