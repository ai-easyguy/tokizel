import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../providers/provider_id.dart';
import '../usage/models.dart';
import '../usage/pace_calculator.dart';
import '../usage/usage_analytics.dart';

class ProviderMeta {
  const ProviderMeta({
    this.planLabel,
    this.lastSuccessAt,
    this.lastAttemptAt,
    this.authFailCount = 0,
    this.loggedOut = false,
    this.lastError,
  });

  final String? planLabel;
  final DateTime? lastSuccessAt;
  final DateTime? lastAttemptAt;
  final int authFailCount;
  final bool loggedOut;
  final String? lastError;
}

/// Local history (TRD §9). Times are epoch ms. Opened separately by the UI
/// isolate and the background isolate; SQLite handles the locking.
class UsageDb {
  UsageDb._(this._db);
  final Database _db;

  /// 30 days for the History tab plus a margin (PRD §10.4).
  static const retention = Duration(days: 35);

  static Future<UsageDb> open({String? path}) async {
    final dbPath = path ?? p.join(await getDatabasesPath(), 'usage.db');
    final db = await openDatabase(
      dbPath,
      // sqflite's Android singleton is shared across Flutter engines. A worker
      // closing it must not invalidate the foreground login's native handle.
      singleInstance: false,
      version: 1,
      onConfigure: (db) async {
        await db.rawQuery('PRAGMA journal_mode=WAL');
        await db.execute('PRAGMA busy_timeout=5000');
      },
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE snapshots (
            id INTEGER PRIMARY KEY,
            provider TEXT NOT NULL,
            window_key TEXT NOT NULL,
            used_percent REAL NOT NULL,
            resets_at INTEGER,
            length_min INTEGER,
            model_name TEXT,
            allowance_percent REAL,
            fetched_at INTEGER NOT NULL
          )''');
        await db.execute('CREATE INDEX idx_snap ON snapshots(provider, window_key, fetched_at)');
        await db.execute('''
          CREATE TABLE notify_log (
            provider TEXT NOT NULL,
            window_key TEXT NOT NULL,
            kind TEXT NOT NULL,
            cycle_reset_at INTEGER NOT NULL,
            sent_at INTEGER NOT NULL,
            PRIMARY KEY (provider, window_key, kind, cycle_reset_at)
          )''');
        await db.execute('''
          CREATE TABLE meta (
            provider TEXT PRIMARY KEY,
            plan_label TEXT,
            last_success_at INTEGER,
            last_attempt_at INTEGER,
            fail_count INTEGER NOT NULL DEFAULT 0,
            logged_out INTEGER NOT NULL DEFAULT 0,
            last_error TEXT
          )''');
      },
    );
    return UsageDb._(db);
  }

  Future<void> close() => _db.close();

  Future<void> insertSnapshot(UsageSnapshot s) async {
    final batch = _db.batch();
    for (final w in s.windows) {
      batch.insert('snapshots', {
        'provider': s.provider.name,
        'window_key': w.key,
        'used_percent': w.usedPercent,
        'resets_at': w.resetsAt?.millisecondsSinceEpoch,
        'length_min': w.length.inMinutes,
        'model_name': w.modelName,
        'allowance_percent': w.allowancePercent,
        'fetched_at': s.fetchedAt.millisecondsSinceEpoch,
      });
    }
    await batch.commit(noResult: true);
  }

  /// The most recent snapshot for [p], rebuilt from its rows.
  Future<UsageSnapshot?> latest(ProviderId p) async {
    final last = await _db.rawQuery(
      'SELECT MAX(fetched_at) AS t FROM snapshots WHERE provider = ?',
      [p.name],
    );
    final t = last.first['t'] as int?;
    if (t == null) return null;
    final rows = await _db.query(
      'snapshots',
      where: 'provider = ? AND fetched_at = ?',
      whereArgs: [p.name, t],
      orderBy: 'id',
    );
    final meta = await getMeta(p);
    return UsageSnapshot(
      provider: p,
      planLabel: meta.planLabel,
      fetchedAt: DateTime.fromMillisecondsSinceEpoch(t),
      windows: rows.map(_windowFromRow).toList(),
    );
  }

  UsageWindow _windowFromRow(Map<String, Object?> r) {
    final key = r['window_key'] as String;
    final resets = r['resets_at'] as int?;
    return UsageWindow(
      key: key,
      kind: UsageWindow.kindForKey(key),
      usedPercent: (r['used_percent'] as num).toDouble(),
      resetsAt: resets == null ? null : DateTime.fromMillisecondsSinceEpoch(resets, isUtc: true),
      length: Duration(minutes: (r['length_min'] as int?) ?? 0),
      modelName: r['model_name'] as String?,
      allowancePercent: (r['allowance_percent'] as num?)?.toDouble(),
    );
  }

  Future<List<PaceSample>> samples(ProviderId p, String windowKey, DateTime since) async {
    final rows = await _db.query(
      'snapshots',
      columns: ['used_percent', 'fetched_at'],
      where: 'provider = ? AND window_key = ? AND fetched_at >= ?',
      whereArgs: [p.name, windowKey, since.millisecondsSinceEpoch],
      orderBy: 'fetched_at',
    );
    return [
      for (final r in rows)
        PaceSample(
          DateTime.fromMillisecondsSinceEpoch(r['fetched_at'] as int),
          (r['used_percent'] as num).toDouble(),
        ),
    ];
  }

  /// Readings of one limit since [since], oldest first, for the Patterns and
  /// History tabs.
  Future<List<HistoryPoint>> history(ProviderId p, String windowKey, DateTime since) async {
    final rows = await _db.query(
      'snapshots',
      columns: ['used_percent', 'resets_at', 'fetched_at'],
      where: 'provider = ? AND window_key = ? AND fetched_at >= ?',
      whereArgs: [p.name, windowKey, since.millisecondsSinceEpoch],
      orderBy: 'fetched_at',
    );
    return [
      for (final r in rows)
        HistoryPoint(
          DateTime.fromMillisecondsSinceEpoch(r['fetched_at'] as int),
          (r['used_percent'] as num).toDouble(),
          r['resets_at'] == null
              ? null
              : DateTime.fromMillisecondsSinceEpoch(r['resets_at'] as int, isUtc: true),
        ),
    ];
  }

  Future<ProviderMeta> getMeta(ProviderId p) async {
    final rows = await _db.query('meta', where: 'provider = ?', whereArgs: [p.name]);
    if (rows.isEmpty) return const ProviderMeta();
    final r = rows.first;
    DateTime? t(String k) => r[k] == null ? null : DateTime.fromMillisecondsSinceEpoch(r[k] as int);
    return ProviderMeta(
      planLabel: r['plan_label'] as String?,
      lastSuccessAt: t('last_success_at'),
      lastAttemptAt: t('last_attempt_at'),
      authFailCount: (r['fail_count'] as int?) ?? 0,
      loggedOut: (r['logged_out'] as int? ?? 0) == 1,
      lastError: r['last_error'] as String?,
    );
  }

  Future<void> _upsertMeta(ProviderId p, Map<String, Object?> values) async {
    // Two connections can both observe a missing row. INSERT OR IGNORE handles
    // that race; REPLACE would erase fields written by the other job. This also
    // works on older Android SQLite versions that do not support UPSERT syntax.
    await _db.insert('meta', {'provider': p.name}, conflictAlgorithm: ConflictAlgorithm.ignore);
    await _db.update('meta', values, where: 'provider = ?', whereArgs: [p.name]);
  }

  Future<void> markAttempt(ProviderId p, DateTime at) =>
      _upsertMeta(p, {'last_attempt_at': at.millisecondsSinceEpoch});

  Future<void> markSuccess(ProviderId p, DateTime at, String? planLabel) => _upsertMeta(p, {
        'last_success_at': at.millisecondsSinceEpoch,
        'fail_count': 0,
        'logged_out': 0,
        'last_error': null,
        if (planLabel != null) 'plan_label': planLabel,
      });

  /// Returns the new consecutive auth-failure count.
  Future<int> markAuthFailure(ProviderId p) async {
    final m = await getMeta(p);
    final n = m.authFailCount + 1;
    await _upsertMeta(p, {'fail_count': n, 'last_error': 'unauthorized', if (n >= 2) 'logged_out': 1});
    return n;
  }

  Future<void> markError(ProviderId p, String error) => _upsertMeta(p, {'last_error': error});

  /// Fresh login: clear the logged-out state and its alert key.
  Future<void> resetAuth(ProviderId p) async {
    await _upsertMeta(p, {'fail_count': 0, 'logged_out': 0, 'last_error': null});
    await _db.delete('notify_log', where: 'provider = ? AND kind = ?', whereArgs: [p.name, 'logout']);
  }

  /// Records an alert. Returns false if this exact alert was already sent.
  Future<bool> tryLogNotification(ProviderId p, String windowKey, String kind, int cycleKey) async {
    final id = await _db.insert(
      'notify_log',
      {
        'provider': p.name,
        'window_key': windowKey,
        'kind': kind,
        'cycle_reset_at': cycleKey,
        'sent_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    return id != 0;
  }

  Future<void> deleteProvider(ProviderId p) async {
    await _db.delete('snapshots', where: 'provider = ?', whereArgs: [p.name]);
    await _db.delete('notify_log', where: 'provider = ?', whereArgs: [p.name]);
    await _db.delete('meta', where: 'provider = ?', whereArgs: [p.name]);
  }

  Future<void> prune(DateTime now) async {
    final cutoff = now.subtract(retention).millisecondsSinceEpoch;
    await _db.delete('snapshots', where: 'fetched_at < ?', whereArgs: [cutoff]);
    // Logout alerts stay until the next login, however long that takes.
    await _db.delete('notify_log', where: 'sent_at < ? AND kind != ?', whereArgs: [cutoff, 'logout']);
  }
}
