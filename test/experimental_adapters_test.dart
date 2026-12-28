import 'dart:convert';

import 'package:ai_usage_monitor/core/providers/gemini_adapter.dart';
import 'package:ai_usage_monitor/core/providers/grok_adapter.dart';
import 'package:ai_usage_monitor/core/usage/models.dart';
import 'package:flutter_test/flutter_test.dart';

/// F15/F16. All payloads below are made up to the documented field names;
/// no real account data.
void main() {
  final now = DateTime.utc(2026, 12, 12, 4, 0);

  group('Gemini', () {
    Map<String, Object?> pool(String name, Object pct, Object? reset) => {
          'pool': name,
          'percentageUsed': pct,
          'windowRefreshesAt': ?reset,
        };

    test('plain JSON: fraction becomes percent, both reset formats', () {
      final body = jsonEncode({
        'usage': [
          pool('GXU_FIVE_HOURLY', 0.42, '2026-12-12T06:30:00Z'),
          pool('GXU_WEEKLY', 0.07, {'seconds': 1797240000}),
        ],
      });
      final s = GeminiAdapter.parseUsage([body], now: now);
      final five = s.windows.firstWhere((w) => w.key == 'five_hour');
      final week = s.windows.firstWhere((w) => w.key == 'weekly');
      expect(five.usedPercent, closeTo(42, 0.001));
      expect(five.kind, WindowKind.fiveHour);
      expect(five.resetsAt, DateTime.utc(2026, 12, 12, 6, 30));
      expect(week.usedPercent, closeTo(7, 0.001));
      expect(week.resetsAt, DateTime.fromMillisecondsSinceEpoch(1797240000 * 1000, isUtc: true));
      expect(week.length, const Duration(days: 7));
    });

    test('XSSI prefix and JSON packed inside a JSON string', () {
      final inner = jsonEncode([pool('GXU_WEEKLY', 55, null)]);
      final body = ")]}'\n${jsonEncode([
            ['wrb.fr', 'abc', inner]
          ])}";
      final s = GeminiAdapter.parseUsage([body], now: now);
      expect(s.windows.single.key, 'weekly');
      expect(s.windows.single.usedPercent, 55); // above 1: already a percent
    });

    test('inline script text with other code around the JSON', () {
      final script = 'var a = 1; window.x = ${jsonEncode({'p': pool('GXU_FIVE_HOURLY', 1, null)})}; f("}");';
      final s = GeminiAdapter.parseUsage([script], now: now);
      expect(s.windows.single.usedPercent, 100);
    });

    test('nothing usable: endpointChanged, without page text in the message', () {
      expect(
        () => GeminiAdapter.parseUsage(['{"hello":"GXU_ nothing here"}'], now: now),
        throwsA(isA<FetchException>()
            .having((e) => e.error, 'error', FetchError.endpointChanged)
            .having((e) => e.detail, 'detail', isNot(contains('hello')))),
      );
    });

    test('jsonValues skips unbalanced and unrelated blocks', () {
      final values = jsonValues('x {"a": "GXU_1"} y [1,2] z {"b": "{not closed"} {', mustContain: 'GXU_');
      expect(values, [
        {'a': 'GXU_1'}
      ]);
    });
  });

  group('Grok', () {
    test('remaining of total, wait time and window length', () {
      final w = GrokAdapter.parseRateLimit(
        {'remainingQueries': 15, 'totalQueries': 20, 'windowSizeSeconds': 7200, 'waitTimeSeconds': 600},
        model: 'grok-4-auto',
        now: now,
      )!;
      expect(w.key, 'rolling:grok-4-auto');
      expect(w.kind, WindowKind.rolling);
      expect(w.usedPercent, 25);
      expect(w.resetsAt, now.add(const Duration(minutes: 10)));
      expect(w.length, const Duration(hours: 2));
    });

    test('count inside the effort block; no total but none left is 100%', () {
      final w = GrokAdapter.parseRateLimit(
        {'highEffortRateLimits': {'remainingQueries': 0}},
        model: 'm',
        now: now,
      )!;
      expect(w.usedPercent, 100);
      expect(w.length, const Duration(hours: 2)); // default
    });

    test('unknown shape or no total with some left: null', () {
      expect(GrokAdapter.parseRateLimit({'tokens': 3}, model: 'm', now: now), isNull);
      expect(GrokAdapter.parseRateLimit({'remainingQueries': 4}, model: 'm', now: now), isNull);
      expect(GrokAdapter.parseRateLimit('text', model: 'm', now: now), isNull);
      expect(
        GrokAdapter.parseRateLimit({'remainingQueries': 4}, model: 'm', fallbackTotal: 8, now: now)!.usedPercent,
        50,
      );
    });
  });
}
