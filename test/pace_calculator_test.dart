import 'package:ai_usage_monitor/core/usage/models.dart';
import 'package:ai_usage_monitor/core/usage/pace_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

UsageWindow fiveHour(double used, DateTime resetsAt) => UsageWindow(
      key: 'five_hour',
      kind: WindowKind.fiveHour,
      usedPercent: used,
      resetsAt: resetsAt,
      length: const Duration(hours: 5),
    );

void main() {
  final reset = DateTime.utc(2026, 12, 11, 20, 0);
  final start = reset.subtract(const Duration(hours: 5)); // 15:00

  test('level chip thresholds', () {
    expect(levelFor(0), UsageLevel.ok);
    expect(levelFor(49.9), UsageLevel.ok);
    expect(levelFor(50), UsageLevel.mid);
    expect(levelFor(79.9), UsageLevel.mid);
    expect(levelFor(80), UsageLevel.warn);
    expect(levelFor(99.9), UsageLevel.warn);
    expect(levelFor(100), UsageLevel.danger);
    expect(levelFor(130), UsageLevel.danger);
  });

  test('right after the cycle starts: says nothing yet', () {
    final now = start.add(const Duration(minutes: 5)); // e ≈ 0.017
    final p = computePace(fiveHour(3, reset), now, const []);
    expect(p.status, PaceStatus.unknown);
    expect(p.projectedPercent, isNull);
  });

  test('no reset time: unknown', () {
    final w = UsageWindow(key: 'five_hour', kind: WindowKind.fiveHour, usedPercent: 40, length: const Duration(hours: 5));
    expect(computePace(w, start, const []).status, PaceStatus.unknown);
  });

  test('slow pace with no history uses the cycle average', () {
    final now = start.add(const Duration(hours: 2, minutes: 30)); // half way
    final p = computePace(fiveHour(20, reset), now, const []);
    expect(p.status, PaceStatus.slow);
    expect(p.projectedPercent, closeTo(40, 0.01));
  });

  test('on track around the ideal line', () {
    final now = start.add(const Duration(hours: 2, minutes: 30));
    final p = computePace(fiveHour(50, reset), now, const []);
    expect(p.status, PaceStatus.onTrack);
    expect(p.projectedPercent, closeTo(100, 0.01));
  });

  test('fast but will not run out: uses the recent slope', () {
    final now = start.add(const Duration(hours: 2, minutes: 30));
    // Was flat at 60% for the last hour → recent rate ~0, projection stays ~60.
    final hist = [
      PaceSample(now.subtract(const Duration(minutes: 45)), 60),
      PaceSample(now.subtract(const Duration(minutes: 30)), 60),
      PaceSample(now.subtract(const Duration(minutes: 15)), 60),
    ];
    final p = computePace(fiveHour(60, reset), now, hist);
    expect(p.status, PaceStatus.fast);
    expect(p.projectedPercent, closeTo(60, 0.5));
  });

  test('will run out: gives the time', () {
    final now = start.add(const Duration(hours: 1)); // e = 0.2
    // 1%/min over the last 30 minutes.
    final hist = [
      PaceSample(now.subtract(const Duration(minutes: 30)), 30),
      PaceSample(now.subtract(const Duration(minutes: 20)), 40),
      PaceSample(now.subtract(const Duration(minutes: 10)), 50),
    ];
    final p = computePace(fiveHour(60, reset), now, hist);
    expect(p.status, PaceStatus.willRunOut);
    expect(p.projectedPercent, 100);
    expect(p.runOutAt, now.add(const Duration(minutes: 40)));
  });

  test('samples from the previous cycle are ignored', () {
    final now = start.add(const Duration(hours: 1));
    final hist = [
      PaceSample(start.subtract(const Duration(minutes: 20)), 95),
      PaceSample(start.subtract(const Duration(minutes: 10)), 99),
      PaceSample(start.add(const Duration(minutes: 30)), 5),
    ];
    // Only one in-cycle sample + now → average rate 10%/60min.
    final p = computePace(fiveHour(10, reset), now, hist);
    expect(p.status, PaceStatus.slow);
    expect(p.projectedPercent, closeTo(50, 0.01));
  });

  test('falling usage (reset just happened) never gives a negative rate', () {
    final now = start.add(const Duration(hours: 1));
    final hist = [
      PaceSample(now.subtract(const Duration(minutes: 30)), 40),
      PaceSample(now.subtract(const Duration(minutes: 20)), 30),
      PaceSample(now.subtract(const Duration(minutes: 10)), 20),
    ];
    final p = computePace(fiveHour(10, reset), now, hist);
    expect(p.ratePerMinute, greaterThanOrEqualTo(0));
    expect(p.projectedPercent, greaterThanOrEqualTo(10));
  });

  test('100% and above: exhausted', () {
    final now = start.add(const Duration(hours: 3));
    expect(computePace(fiveHour(100, reset), now, const []).status, PaceStatus.exhausted);
    expect(computePace(fiveHour(112, reset), now, const []).status, PaceStatus.exhausted);
  });

  test('new cycle detection', () {
    final prev = fiveHour(80, reset);
    final next = fiveHour(2, reset.add(const Duration(hours: 5)));
    expect(isNewCycle(prev, next), isTrue);
    // Same cycle, reset time jitter only.
    expect(isNewCycle(prev, fiveHour(81, reset.add(const Duration(milliseconds: 30)))), isFalse);
  });
}
