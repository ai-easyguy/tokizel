import 'package:ai_usage_monitor/core/usage/usage_analytics.dart';
import 'package:flutter_test/flutter_test.dart';

/// PRD §10.5: "these readings in → this result out". Times are local on
/// purpose: weekday/hour patterns follow the phone's time zone.
void main() {
  // 2026-12-07 is a Monday.
  DateTime mon(int hour, [int minute = 0]) => DateTime(2026, 12, 7, hour, minute);
  DateTime day(int d, int hour, [int minute = 0]) => DateTime(2026, 12, d, hour, minute);

  group('splitByGap', () {
    test('starts a new run after a hole longer than the gap', () {
      final runs = splitByGap([
        HistoryPoint(mon(9), 10),
        HistoryPoint(mon(9, 15), 11),
        HistoryPoint(mon(9, 30), 12),
        HistoryPoint(mon(12), 20),
        HistoryPoint(mon(12, 15), 21),
      ], const Duration(hours: 1));
      expect(runs.map((r) => r.length), [3, 2]);
    });

    test('no readings: no runs', () {
      expect(splitByGap(const [], const Duration(hours: 1)), isEmpty);
    });
  });

  group('usageSlices', () {
    test('uses the increase between readings and skips flat stretches', () {
      final slices = usageSlices([
        HistoryPoint(mon(9), 10),
        HistoryPoint(mon(9, 15), 12),
        HistoryPoint(mon(9, 30), 12),
      ]);
      expect(slices, hasLength(1));
      expect(slices.single.delta, 2);
    });

    test('drops a stretch with no readings for over 6 hours', () {
      final slices = usageSlices([
        HistoryPoint(mon(1), 10),
        HistoryPoint(mon(8), 30), // 7 h hole: when it was used is unknown
        HistoryPoint(mon(8, 15), 31),
      ]);
      expect(slices, hasLength(1));
      expect(slices.single.delta, 1);
    });

    test('after a reset only the new value counts', () {
      final r1 = day(8, 0), r2 = day(15, 0);
      final slices = usageSlices([
        HistoryPoint(day(7, 23, 30), 90, r1),
        HistoryPoint(day(8, 0, 30), 3, r2),
      ]);
      expect(slices.single.delta, 3);
    });
  });

  group('computePatterns', () {
    test('puts usage in the weekday and hour it happened', () {
      final s = computePatterns([HistoryPoint(mon(9), 10), HistoryPoint(mon(10), 20)]);
      expect(s.grid[0][9], closeTo(10, 1e-9));
      expect(s.total, closeTo(10, 1e-9));
    });

    test('splits a stretch that crosses the hour evenly over time', () {
      final s = computePatterns([HistoryPoint(mon(9, 30), 10), HistoryPoint(mon(10, 30), 20)]);
      expect(s.grid[0][9], closeTo(5, 1e-9));
      expect(s.grid[0][10], closeTo(5, 1e-9));
    });

    test('under three days of history is not enough', () {
      final s = computePatterns([HistoryPoint(mon(9), 10), HistoryPoint(day(8, 10), 20)]);
      expect(s.spanDays, 2);
      expect(s.enough, isFalse);
    });

    test('no readings: empty and not enough', () {
      final s = computePatterns(const []);
      expect(s.total, 0);
      expect(s.spanDays, 0);
      expect(s.enough, isFalse);
      expect(s.peakStartHour, isNull);
      expect(s.busiestWeekday, isNull);
    });

    test('peak hours, busiest weekday and daily averages', () {
      final s = computePatterns([
        HistoryPoint(mon(14), 10), HistoryPoint(mon(15), 16), // Mon +6
        HistoryPoint(day(8, 14), 16), HistoryPoint(day(8, 15), 19), // Tue +3
        HistoryPoint(day(9, 20), 19), HistoryPoint(day(9, 21), 20), // Wed +1
      ]);
      expect(s.enough, isTrue);
      expect(s.spanDays, 3);
      expect(s.total, closeTo(10, 1e-9));
      // 9 of 10 points fell in the 14:00 hour; the block is centred on it.
      expect(s.peakStartHour, 13);
      expect(s.peakShare, closeTo(0.9, 1e-9));
      expect(s.busiestWeekday, 0);
      expect(s.weekdayAverage[0], closeTo(6, 1e-9));
      expect(s.weekdayAverage[1], closeTo(3, 1e-9));
      expect(s.weekendDays, 0);
      expect(s.weekdayDayAverage, closeTo(10 / 3, 1e-9));
    });

    test('weekend against weekdays uses the average per day', () {
      // Fri 11 Dec .. Mon 14 Dec: 2 weekdays, 2 weekend days.
      final s = computePatterns([
        HistoryPoint(day(11, 10), 0), HistoryPoint(day(11, 11), 2), // Fri +2
        HistoryPoint(day(12, 10), 2), HistoryPoint(day(12, 11), 8), // Sat +6
        HistoryPoint(day(13, 10), 8), HistoryPoint(day(13, 11), 10), // Sun +2
        HistoryPoint(day(14, 10), 10), HistoryPoint(day(14, 11), 12), // Mon +2
      ]);
      expect(s.weekendDays, 2);
      expect(s.workDays, 2);
      expect(s.weekendDayAverage, closeTo(4, 1e-9));
      expect(s.weekdayDayAverage, closeTo(2, 1e-9));
      expect(s.busiestWeekday, 5); // Saturday
    });
  });

  group('computeCycles', () {
    const week = Duration(days: 7);
    final r1 = day(7, 0), r2 = day(14, 0);

    test('groups by reset time, newest first, with peak and blocked time', () {
      final cycles = computeCycles([
        HistoryPoint(day(5, 10), 80, r1),
        HistoryPoint(day(6, 10), 100, r1),
        HistoryPoint(day(6, 12), 100, r1),
        HistoryPoint(day(7, 1), 2, r2),
        HistoryPoint(day(8, 1), 10, r2),
      ], week, day(8, 2));

      expect(cycles, hasLength(2));
      final current = cycles[0], past = cycles[1];
      expect(current.finished, isFalse);
      expect(current.peak, 10);
      expect(current.end, r2);
      expect(current.start, r2.subtract(week));
      expect(current.blocked, Duration.zero);

      expect(past.finished, isTrue);
      expect(past.peak, 100);
      // 10:00 → 12:00 between readings, then 12:00 → the reset at midnight.
      expect(past.blocked, const Duration(hours: 14));
    });

    test('a period still at 100% is blocked only up to now', () {
      final cycles = computeCycles([
        HistoryPoint(day(8, 9), 100, r2),
      ], week, day(8, 12));
      expect(cycles.single.finished, isFalse);
      expect(cycles.single.blocked, const Duration(hours: 3));
    });

    test('an unused limit with a sliding reset time is one period', () {
      final cycles = computeCycles([
        HistoryPoint(day(8, 9), 0, day(15, 9)),
        HistoryPoint(day(8, 12), 0, day(15, 12)),
        HistoryPoint(day(8, 15), 0, day(15, 15)),
      ], week, day(8, 16));
      expect(cycles, hasLength(1));
      expect(cycles.single.finished, isFalse);
    });

    test('finished periods in which nothing was used are left out', () {
      final cycles = computeCycles([
        HistoryPoint(day(6, 9), 0, r1),
        HistoryPoint(day(7, 1), 4, r2),
      ], week, day(7, 2));
      expect(cycles, hasLength(1));
      expect(cycles.single.peak, 4);
    });

    test('no readings: no periods', () {
      expect(computeCycles(const [], week, day(8, 0)), isEmpty);
    });
  });

  group('forecastAccuracy', () {
    const week = Duration(days: 7);
    const lead = Duration(days: 1);
    final r1 = day(7, 0), r2 = day(14, 0);

    /// A steady 10 points a day from 30 Nov, read every 6 hours.
    List<HistoryPoint> steadyWeek() => [
          for (var h = 0; h <= 138; h += 6)
            HistoryPoint(DateTime(2026, 11, 30).add(Duration(hours: h)), h / 24 * 10, r1),
          HistoryPoint(day(6, 23, 30), 69.8, r1),
        ];

    test('compares the forecast made one day before with the final value', () {
      final records = forecastAccuracy(
        [...steadyWeek(), HistoryPoint(day(7, 6), 1, r2)],
        week,
        lead,
        day(7, 7),
      );
      expect(records, hasLength(1)); // the running period is not judged
      expect(records.single.end, r1);
      expect(records.single.predicted, closeTo(70, 0.5));
      expect(records.single.actual, 69.8);
      expect(meanAbsoluteError(records), closeTo(0.2, 0.5));
    });

    test('a period that is still running has no result', () {
      expect(forecastAccuracy(steadyWeek(), week, lead, day(6, 23, 45)), isEmpty);
    });

    test('skips a period with no reading near the forecast time', () {
      final records = forecastAccuracy([
        HistoryPoint(day(1, 9), 5, r1),
        HistoryPoint(day(1, 10), 6, r1),
        HistoryPoint(day(7, 6), 1, r2),
      ], week, lead, day(7, 7));
      expect(records, isEmpty);
    });

    test('no finished periods: mean error is zero', () {
      expect(meanAbsoluteError(const []), 0);
    });
  });
}
