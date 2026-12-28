import 'dart:math' as math;

import 'models.dart';
import 'pace_calculator.dart';

/// One stored reading of one limit (a row of the local history).
class HistoryPoint {
  const HistoryPoint(this.at, this.usedPercent, [this.resetsAt]);
  final DateTime at;
  final double usedPercent;
  final DateTime? resetsAt;
}

/// PRD §10: everything the Patterns and History tabs show is computed here
/// from readings already on the phone. Pure functions — same input, same
/// output — so they are tested without a database or a screen.

/// Reset times jitter by a few seconds between fetches; a real new cycle
/// moves the reset by hours.
const _cycleSlack = Duration(minutes: 30);

bool _startsNewCycle(HistoryPoint a, HistoryPoint b) {
  // An unused limit may report a reset time that keeps sliding forward.
  if (a.usedPercent <= 0 && b.usedPercent <= 0) return false;
  final ar = a.resetsAt, br = b.resetsAt;
  if (ar != null && br != null && br.isAfter(ar.add(_cycleSlack))) return true;
  // The value can only fall when the limit was reset.
  return b.usedPercent < a.usedPercent;
}

/// Splits readings into drawable runs: a new run starts after a hole longer
/// than [gap], so the chart never joins points across missing history.
List<List<HistoryPoint>> splitByGap(List<HistoryPoint> points, Duration gap) {
  final out = <List<HistoryPoint>>[];
  for (final p in points) {
    if (out.isEmpty || p.at.difference(out.last.last.at) > gap) {
      out.add([p]);
    } else {
      out.last.add(p);
    }
  }
  return out;
}

/// Usage that happened between two neighbouring readings.
class UsageSlice {
  const UsageSlice(this.start, this.end, this.delta);
  final DateTime start, end;

  /// Percentage points of the limit used in this stretch.
  final double delta;
}

/// Turns readings into "how much was used when". Stretches longer than
/// [maxGap] are dropped: nobody knows when inside them the usage happened.
List<UsageSlice> usageSlices(
  List<HistoryPoint> points, {
  Duration maxGap = const Duration(hours: 6),
}) {
  final out = <UsageSlice>[];
  for (var i = 1; i < points.length; i++) {
    final a = points[i - 1], b = points[i];
    if (!b.at.isAfter(a.at)) continue;
    if (b.at.difference(a.at) > maxGap) continue;
    // After a reset the counter restarted from zero.
    final delta = _startsNewCycle(a, b) ? b.usedPercent : b.usedPercent - a.usedPercent;
    if (delta <= 0) continue;
    out.add(UsageSlice(a.at, b.at, delta));
  }
  return out;
}

class PatternStats {
  const PatternStats({
    required this.grid,
    required this.weekdayAverage,
    required this.total,
    required this.spanDays,
    required this.dayCount,
    this.peakStartHour,
    this.peakShare = 0,
    this.weekendDayAverage = 0,
    this.weekdayDayAverage = 0,
    this.busiestWeekday,
  });

  /// Minimum calendar days of history before patterns mean anything.
  static const minDays = 3;

  /// `grid[weekday][hour]`, weekday 0 = Monday, in percentage points.
  final List<List<double>> grid;

  /// Average per calendar day for each weekday (0 = Monday).
  final List<double> weekdayAverage;
  final double total;

  /// Calendar days between the first and last reading, inclusive.
  final int spanDays;

  /// How many Mondays, Tuesdays, ... those days include (0 = Monday).
  final List<int> dayCount;
  int get weekendDays => dayCount[5] + dayCount[6];
  int get workDays => spanDays - weekendDays;

  /// Start hour of the busiest 3-hour block, and its share of [total] (0..1).
  final int? peakStartHour;
  final double peakShare;

  /// Average per Saturday/Sunday and per Monday–Friday day.
  final double weekendDayAverage, weekdayDayAverage;
  final int? busiestWeekday;

  bool get enough => spanDays >= minDays && total > 0;

  double get maxCell => grid.fold(0.0, (m, row) => math.max(m, row.fold(0.0, math.max)));
}

/// Weekday × hour usage in the phone's local time.
PatternStats computePatterns(List<HistoryPoint> points) {
  final grid = List.generate(7, (_) => List.filled(24, 0.0));
  var total = 0.0;

  for (final s in usageSlices(points)) {
    final start = s.start.toLocal(), end = s.end.toLocal();
    final spanMs = end.difference(start).inMilliseconds;
    if (spanMs <= 0) continue;
    var t = start;
    while (t.isBefore(end)) {
      final nextHour = DateTime(t.year, t.month, t.day, t.hour).add(const Duration(hours: 1));
      final segEnd = nextHour.isBefore(end) ? nextHour : end;
      final part = s.delta * segEnd.difference(t).inMilliseconds / spanMs;
      grid[t.weekday - 1][t.hour] += part;
      total += part;
      t = segEnd;
    }
  }

  // How many Mondays, Tuesdays, ... the history covers.
  final dayCount = List.filled(7, 0);
  var spanDays = 0;
  if (points.isNotEmpty) {
    final first = points.first.at.toLocal(), last = points.last.at.toLocal();
    var d = DateTime(first.year, first.month, first.day);
    final lastDay = DateTime(last.year, last.month, last.day);
    while (!d.isAfter(lastDay)) {
      dayCount[d.weekday - 1]++;
      spanDays++;
      d = DateTime(d.year, d.month, d.day + 1);
    }
  }

  final weekdaySum = [for (final row in grid) row.fold(0.0, (a, b) => a + b)];
  final weekdayAverage = [
    for (var i = 0; i < 7; i++) dayCount[i] == 0 ? 0.0 : weekdaySum[i] / dayCount[i],
  ];

  int? peakStart;
  var peakSum = 0.0, peakMid = 0.0;
  if (total > 0) {
    final hourSum = [
      for (var h = 0; h < 24; h++) grid.fold(0.0, (a, row) => a + row[h]),
    ];
    for (var h = 0; h <= 21; h++) {
      final sum = hourSum[h] + hourSum[h + 1] + hourSum[h + 2];
      final mid = hourSum[h + 1];
      // Equal blocks: prefer the one centred on the busier hour.
      final tie = (sum - peakSum).abs() < 1e-9;
      if ((!tie && sum > peakSum) || (tie && mid > peakMid)) {
        peakSum = sum;
        peakMid = mid;
        peakStart = h;
      }
    }
  }

  final weekendDays = dayCount[5] + dayCount[6];
  final workDays = dayCount.sublist(0, 5).fold(0, (a, b) => a + b);
  final weekendTotal = weekdaySum[5] + weekdaySum[6];
  final workTotal = weekdaySum.sublist(0, 5).fold(0.0, (a, b) => a + b);

  int? busiest;
  for (var i = 0; i < 7; i++) {
    if (weekdayAverage[i] > 0 && (busiest == null || weekdayAverage[i] > weekdayAverage[busiest])) {
      busiest = i;
    }
  }

  return PatternStats(
    grid: grid,
    weekdayAverage: weekdayAverage,
    total: total,
    spanDays: spanDays,
    dayCount: dayCount,
    peakStartHour: peakStart,
    peakShare: total > 0 ? peakSum / total : 0,
    weekendDayAverage: weekendDays == 0 ? 0 : weekendTotal / weekendDays,
    weekdayDayAverage: workDays == 0 ? 0 : workTotal / workDays,
    busiestWeekday: busiest,
  );
}

List<List<HistoryPoint>> _groupByCycle(List<HistoryPoint> points) {
  final groups = <List<HistoryPoint>>[];
  for (final p in points) {
    if (groups.isEmpty || _startsNewCycle(groups.last.last, p)) {
      groups.add([p]);
    } else {
      groups.last.add(p);
    }
  }
  return groups;
}

DateTime? _cycleEnd(List<HistoryPoint> group) {
  for (final p in group.reversed) {
    if (p.resetsAt != null) return p.resetsAt;
  }
  return null;
}

/// One limit period (e.g. one week of the weekly limit).
class CycleRecord {
  const CycleRecord({
    required this.firstAt,
    required this.lastAt,
    required this.peak,
    required this.last,
    required this.blocked,
    required this.finished,
    this.start,
    this.end,
  });

  /// Period boundaries; null when the service gave no reset time.
  final DateTime? start, end;
  final DateTime firstAt, lastAt;
  final double peak, last;

  /// Time spent at 100% (could not use the service).
  final Duration blocked;
  final bool finished;
}

/// Periods found in the history, newest first.
List<CycleRecord> computeCycles(List<HistoryPoint> points, Duration length, DateTime now) {
  final groups = _groupByCycle(points);
  final out = <CycleRecord>[];
  for (var g = 0; g < groups.length; g++) {
    final group = groups[g];
    final end = _cycleEnd(group);
    final isLast = g == groups.length - 1;

    var blocked = Duration.zero;
    for (var i = 0; i < group.length; i++) {
      if (group[i].usedPercent < 100) continue;
      // Blocked until the next reading, or until the reset after the last one.
      DateTime until;
      if (i + 1 < group.length) {
        until = group[i + 1].at;
      } else {
        until = end ?? group[i].at;
        if (until.isAfter(now)) until = now;
      }
      if (end != null && until.isAfter(end)) until = end;
      if (until.isAfter(group[i].at)) blocked += until.difference(group[i].at);
    }

    final peak = group.fold(0.0, (m, p) => math.max(m, p.usedPercent));
    final finished = !isLast || (end != null && !now.isBefore(end));
    if (finished && peak <= 0) continue;

    out.add(CycleRecord(
      start: end?.subtract(length),
      end: end,
      firstAt: group.first.at,
      lastAt: group.last.at,
      peak: peak,
      last: group.last.usedPercent,
      blocked: blocked,
      finished: finished,
    ));
  }
  return out.reversed.toList();
}

/// A past forecast compared with what really happened.
class AccuracyRecord {
  const AccuracyRecord({required this.end, required this.predicted, required this.actual});
  final DateTime end;
  final double predicted, actual;
  double get error => predicted - actual;
}

/// For every finished period: what the app would have predicted [lead] before
/// the reset, using only readings up to then, against the final value.
/// Nothing is stored for this — it is recomputed from the history. Newest first.
List<AccuracyRecord> forecastAccuracy(
  List<HistoryPoint> points,
  Duration length,
  Duration lead,
  DateTime now,
) {
  final groups = _groupByCycle(points);
  // Both the reading used for the forecast and the final one must be recent
  // enough, or the comparison says more about missing history than accuracy.
  final fresh = Duration(seconds: lead.inSeconds ~/ 2);
  final out = <AccuracyRecord>[];
  for (var g = 0; g < groups.length; g++) {
    final group = groups[g];
    final end = _cycleEnd(group);
    if (end == null) continue;
    final finished = g < groups.length - 1 || !now.isBefore(end);
    if (!finished) continue;

    final at = end.subtract(lead);
    HistoryPoint? basis;
    for (final p in group) {
      if (!p.at.isAfter(at)) basis = p;
    }
    if (basis == null || at.difference(basis.at) > fresh) continue;
    final last = group.last;
    if (!last.at.isAfter(basis.at) || end.difference(last.at) > fresh) continue;
    if (last.usedPercent <= 0) continue;

    final pace = computePace(
      UsageWindow(
        key: 'history',
        kind: WindowKind.other,
        usedPercent: basis.usedPercent,
        resetsAt: end,
        length: length,
      ),
      basis.at,
      [
        for (final p in group)
          if (!p.at.isAfter(basis.at)) PaceSample(p.at, p.usedPercent),
      ],
    );
    final predicted = pace.projectedPercent;
    if (predicted == null) continue;
    out.add(AccuracyRecord(end: end, predicted: predicted, actual: math.min(100, last.usedPercent)));
  }
  return out.reversed.toList();
}

double meanAbsoluteError(List<AccuracyRecord> records) =>
    records.isEmpty ? 0 : records.fold(0.0, (a, r) => a + r.error.abs()) / records.length;
