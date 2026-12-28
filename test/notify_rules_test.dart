import 'package:ai_usage_monitor/core/notifications/notify_rules.dart';
import 'package:ai_usage_monitor/core/usage/models.dart';
import 'package:flutter_test/flutter_test.dart';

UsageWindow w(String key, double used, DateTime reset) => UsageWindow(
      key: key,
      kind: UsageWindow.kindForKey(key),
      usedPercent: used,
      resetsAt: reset,
      length: const Duration(hours: 5),
    );

void main() {
  final reset = DateTime.utc(2026, 12, 11, 18, 29, 59, 891);

  List<NotifyEvent> eval(List<UsageWindow> prev, List<UsageWindow> cur,
          {bool t = true, bool r = true, int pct = 90}) =>
      evaluateNotifications(
          previous: prev, current: cur, thresholdEnabled: t, thresholdPercent: pct, resetEnabled: r);

  test('90% fires, below does not, switch off silences it', () {
    expect(eval([], [w('five_hour', 89.9, reset)]), isEmpty);
    final e = eval([], [w('five_hour', 90, reset)]);
    expect(e.single.kind, NotifyKind.threshold);
    expect(e.single.logKind, 'threshold@90');
    expect(eval([], [w('five_hour', 95, reset)], t: false), isEmpty);
  });

  test('user-chosen level (F17): fires at that level, and a new level is a new alert', () {
    expect(eval([], [w('weekly', 69, reset)], pct: 70), isEmpty);
    final at70 = eval([], [w('weekly', 72, reset)], pct: 70).single;
    expect(at70.percent, 70);
    expect(at70.logKind, 'threshold@70');
    // Same window and cycle, level raised to 95: a different dedupe kind.
    expect(eval([], [w('weekly', 96, reset)], pct: 95).single.logKind, 'threshold@95');
    expect(eval([], [w('weekly', 94, reset)], pct: 95), isEmpty);
  });

  test('same cycle keeps the same dedupe key despite reset-time jitter', () {
    final a = eval([], [w('five_hour', 91, reset)]).single.cycleKey;
    final b = eval([], [w('five_hour', 93, reset.add(const Duration(microseconds: 26144)))]).single.cycleKey;
    final c = eval([], [w('five_hour', 95, DateTime.utc(2026, 12, 11, 18, 30, 0))]).single.cycleKey;
    expect(a, b);
    expect(a, c);
  });

  test('reset fires only after meaningful use (≥50%) and a real new cycle', () {
    final next = reset.add(const Duration(hours: 5));
    final e = eval([w('weekly', 72, reset)], [w('weekly', 1, next)]);
    expect(e.single.kind, NotifyKind.reset);
    expect(eval([w('weekly', 30, reset)], [w('weekly', 1, next)]), isEmpty);
    expect(eval([w('weekly', 72, reset)], [w('weekly', 1, next)], r: false), isEmpty);
    // Same cycle, usage dropped a little (service correction): not a reset.
    expect(eval([w('weekly', 72, reset)], [w('weekly', 70, reset)]), isEmpty);
  });
}
