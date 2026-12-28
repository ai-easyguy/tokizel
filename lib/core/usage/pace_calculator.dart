import 'dart:math' as math;

import 'models.dart';

/// Status chip / bar color (PRD §4.4).
enum UsageLevel { ok, mid, warn, danger }

UsageLevel levelFor(double usedPercent) {
  if (usedPercent >= 100) return UsageLevel.danger;
  if (usedPercent >= 80) return UsageLevel.warn;
  if (usedPercent >= 50) return UsageLevel.mid;
  return UsageLevel.ok;
}

enum PaceStatus {
  /// No reset time, or less than 5% of the window elapsed — say nothing.
  unknown,
  slow,
  onTrack,
  fast,

  /// Will hit 100% before the reset; see [Pace.runOutAt].
  willRunOut,
  exhausted,
}

class PaceSample {
  const PaceSample(this.at, this.usedPercent);
  final DateTime at;
  final double usedPercent;
}

class Pace {
  const Pace({
    required this.status,
    required this.elapsed,
    this.projectedPercent,
    this.runOutAt,
    this.ratePerMinute,
  });

  final PaceStatus status;

  /// Share of the window already gone, 0..1.
  final double elapsed;

  /// Expected used % at reset (capped at 100 for display). Null when unknown.
  final double? projectedPercent;
  final DateTime? runOutAt;
  final double? ratePerMinute;
}

/// TRD §6. Pure function: same inputs → same output, easy to unit test.
Pace computePace(UsageWindow w, DateTime now, List<PaceSample> history) {
  final u = w.usedPercent;
  final r = w.resetsAt;
  final lenMin = w.length.inSeconds / 60.0;

  if (u >= 100) {
    return Pace(status: PaceStatus.exhausted, elapsed: 1, projectedPercent: 100, runOutAt: null);
  }
  if (r == null || lenMin <= 0) {
    return const Pace(status: PaceStatus.unknown, elapsed: 0);
  }

  final start = r.subtract(w.length);
  final sinceStartMin = now.difference(start).inSeconds / 60.0;
  final untilResetMin = math.max(0.0, r.difference(now).inSeconds / 60.0);
  final e = (sinceStartMin / lenMin).clamp(0.0, 1.0);
  if (e < 0.05) return Pace(status: PaceStatus.unknown, elapsed: e);

  // Recent slope (linear regression) when there are enough samples in this cycle.
  final lookback = w.length <= const Duration(hours: 6) ? const Duration(minutes: 60) : const Duration(hours: 24);
  final from = now.subtract(lookback);
  final pts = <PaceSample>[
    for (final s in history)
      if (!s.at.isBefore(start) && !s.at.isBefore(from) && !s.at.isAfter(now)) s,
    PaceSample(now, u),
  ];
  double? rate = pts.length >= 3 ? _slopePerMinute(pts) : null;
  if (rate == null || rate.isNaN || rate < 0) {
    rate = sinceStartMin > 0 ? u / sinceStartMin : 0.0;
  }

  final projected = u + rate * untilResetMin;
  final ideal = e * 100;
  final ratio = u / math.max(ideal, 1);

  // "Runs out" only when it happens clearly before the reset (≥2% of the
  // window early). Exactly on the ideal line reaches 100% *at* the reset —
  // that is "on pace", not running out.
  DateTime? runOutAt;
  if (projected >= 100 && rate > 0) {
    final at = now.add(Duration(seconds: ((100 - u) / rate * 60).round()));
    final margin = Duration(seconds: (w.length.inSeconds * 0.02).round());
    if (!at.isAfter(r.subtract(margin))) runOutAt = at;
  }

  PaceStatus status;
  if (runOutAt != null) {
    status = PaceStatus.willRunOut;
  } else if (ratio > 1.1) {
    status = PaceStatus.fast;
  } else if (ratio >= 0.9) {
    status = PaceStatus.onTrack;
  } else {
    status = PaceStatus.slow;
  }

  return Pace(
    status: status,
    elapsed: e,
    projectedPercent: math.min(100, projected),
    runOutAt: runOutAt,
    ratePerMinute: rate,
  );
}

double? _slopePerMinute(List<PaceSample> pts) {
  final t0 = pts.first.at;
  final xs = [for (final p in pts) p.at.difference(t0).inSeconds / 60.0];
  final ys = [for (final p in pts) p.usedPercent];
  final n = xs.length;
  final mx = xs.reduce((a, b) => a + b) / n;
  final my = ys.reduce((a, b) => a + b) / n;
  var num = 0.0, den = 0.0;
  for (var i = 0; i < n; i++) {
    num += (xs[i] - mx) * (ys[i] - my);
    den += (xs[i] - mx) * (xs[i] - mx);
  }
  if (den == 0) return null;
  return num / den;
}

/// True when [now] starts a new cycle compared with [prev] (TRD §6 초기화 감지).
bool isNewCycle(UsageWindow prev, UsageWindow now) {
  final pr = prev.resetsAt, nr = now.resetsAt;
  if (pr == null || nr == null) return false;
  return nr.isAfter(pr.add(const Duration(minutes: 30))) && now.usedPercent < prev.usedPercent;
}
