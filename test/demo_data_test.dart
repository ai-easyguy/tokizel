import 'package:ai_usage_monitor/core/providers/provider_id.dart';
import 'package:ai_usage_monitor/features/home/demo_data.dart';
import 'package:flutter_test/flutter_test.dart';

/// F18: demo numbers are believable, repeatable and stay inside 0–100.
void main() {
  final now = DateTime(2026, 12, 12, 13, 34); // a Saturday afternoon

  test('same moment gives the same numbers', () {
    final a = demoHistory(ProviderId.claude, now);
    final b = demoHistory(ProviderId.claude, now);
    expect(a.weekly.length, b.weekly.length);
    expect(a.weekly.map((p) => p.usedPercent), b.weekly.map((p) => p.usedPercent));
  });

  test('30 days of readings, within 0–100, weekly resets on Monday 09:00', () {
    final h = demoHistory(ProviderId.chatgpt, now);
    expect(h.weekly.length, greaterThan(30 * 24 * 3 - 5));
    for (final p in [...h.weekly, ...h.fiveHour]) {
      expect(p.usedPercent, inInclusiveRange(0, 100));
    }
    for (final p in h.weekly) {
      expect(p.resetsAt!.weekday, DateTime.monday);
      expect(p.resetsAt!.hour, 9);
      expect(p.resetsAt!.isAfter(p.at), isTrue);
    }
    // The weekly count goes back to zero at least four times in 30 days.
    var resets = 0;
    for (var i = 1; i < h.weekly.length; i++) {
      if (h.weekly[i].usedPercent < h.weekly[i - 1].usedPercent) resets++;
    }
    expect(resets, greaterThanOrEqualTo(4));
  });

  test('every service has a view with windows', () {
    for (final p in ProviderId.values) {
      final v = demoView(p, now);
      expect(v.connected, isTrue);
      expect(v.windows, isNotEmpty, reason: p.name);
      for (final w in v.windows) {
        expect(w.window.usedPercent, inInclusiveRange(0, 100));
      }
    }
  });
}
