import '../../core/providers/provider_id.dart';
import '../../core/usage/models.dart';
import '../../core/usage/pace_calculator.dart';
import '../../core/usage/usage_analytics.dart';
import '../../core/usage/usage_repository.dart';

/// Demo mode (PRD §11.3, F18): made-up numbers so someone without an account
/// (a Play reviewer, a first-time user) can see every screen. Generated in
/// memory from the clock; never stored, never sent. The same moment always
/// gives the same numbers.
class DemoHistory {
  const DemoHistory(this.fiveHour, this.weekly);
  final List<HistoryPoint> fiveHour, weekly;
}

const _step = Duration(minutes: 20);

/// 30 days of readings every 20 minutes: busy weekday afternoons, lighter
/// evenings and weekends, weekly reset on Monday 09:00.
DemoHistory demoHistory(ProviderId p, DateTime now) {
  if (p == ProviderId.grok) return const DemoHistory([], []);
  final scale = switch (p) {
    ProviderId.claude => 1.0,
    ProviderId.chatgpt => 0.75,
    _ => 0.55,
  };
  final stepMs = _step.inMilliseconds;
  final startStep = now.subtract(const Duration(days: 30)).millisecondsSinceEpoch ~/ stepMs;
  final endStep = now.millisecondsSinceEpoch ~/ stepMs;

  final five = <HistoryPoint>[];
  final weekly = <HistoryPoint>[];
  double fiveUsed = 0, weekUsed = 0;
  DateTime? fiveEnd;
  DateTime? weekReset;

  for (var s = startStep; s <= endStep; s++) {
    final t = DateTime.fromMillisecondsSinceEpoch(s * stepMs);
    weekReset ??= _nextMonday9(t);
    if (!t.isBefore(weekReset)) {
      weekUsed = 0;
      weekReset = _nextMonday9(t);
    }
    if (fiveEnd != null && !t.isBefore(fiveEnd)) {
      fiveUsed = 0;
      fiveEnd = null;
    }
    final use = _activity(t) * scale * (_noise(s, p.index) < 0.75 ? 0.5 + _noise(s, p.index + 7) : 0);
    if (use > 0) {
      fiveEnd ??= t.add(const Duration(hours: 5));
      fiveUsed = (fiveUsed + use * 4.5).clamp(0, 100).toDouble();
      weekUsed = (weekUsed + use * 0.42).clamp(0, 100).toDouble();
    }
    five.add(HistoryPoint(t, _round(fiveUsed), fiveEnd));
    weekly.add(HistoryPoint(t, _round(weekUsed), weekReset));
  }
  return DemoHistory(five, weekly);
}

/// What the home screen shows for [p] in demo mode.
ProviderView demoView(ProviderId p, DateTime now) {
  final windows = <WindowView>[];
  if (p == ProviderId.grok) {
    final w = UsageWindow(
      key: 'rolling:demo',
      kind: WindowKind.rolling,
      usedPercent: 35,
      resetsAt: now.toUtc().add(const Duration(minutes: 48)),
      length: const Duration(hours: 2),
    );
    windows.add(WindowView(w, computePace(w, now, const [])));
  } else {
    final h = demoHistory(p, now);
    windows.add(_view('five_hour', WindowKind.fiveHour, const Duration(hours: 5), h.fiveHour, now));
    windows.add(_view('weekly', WindowKind.weekly, const Duration(days: 7), h.weekly, now));
  }
  return ProviderView(
    provider: p,
    connected: true,
    planLabel: switch (p) {
      ProviderId.claude => 'Claude Pro',
      ProviderId.chatgpt => 'ChatGPT Plus',
      ProviderId.gemini => 'Gemini Pro',
      ProviderId.grok => null,
    },
    windows: windows,
    lastSuccessAt: now.subtract(const Duration(minutes: 3)),
  );
}

WindowView _view(String key, WindowKind kind, Duration length, List<HistoryPoint> points, DateTime now) {
  final last = points.last;
  final w = UsageWindow(
    key: key,
    kind: kind,
    usedPercent: last.usedPercent,
    resetsAt: last.resetsAt?.toUtc(),
    length: length,
  );
  final since = (last.resetsAt ?? now).subtract(length);
  final samples = [
    for (final pt in points)
      if (!pt.at.isBefore(since)) PaceSample(pt.at, pt.usedPercent),
  ];
  return WindowView(w, computePace(w, now, samples));
}

/// Work-hours shape of a week: 0 (asleep) to 1.3 (busy afternoon).
double _activity(DateTime t) {
  final h = t.hour;
  final weekend = t.weekday >= DateTime.saturday;
  final day = h >= 9 && h < 13 ? 1.0 : (h >= 13 && h < 19 ? 1.3 : 0.0);
  final evening = h >= 20 ? 0.7 : (h < 1 ? 0.3 : 0.0);
  return weekend ? day * 0.4 + evening * 1.4 : day + evening;
}

DateTime _nextMonday9(DateTime t) {
  var d = DateTime(t.year, t.month, t.day, 9);
  while (d.weekday != DateTime.monday || !d.isAfter(t)) {
    d = DateTime(d.year, d.month, d.day + 1, 9);
  }
  return d;
}

/// Deterministic 0..1 value for a 20-minute step (no shared random state).
double _noise(int step, int salt) {
  var x = (step * 0x9E3779B1 + salt * 0x85EBCA77) & 0xFFFFFFFF;
  x = ((x ^ (x >> 16)) * 0x45D9F3B) & 0xFFFFFFFF;
  x = ((x ^ (x >> 16)) * 0x45D9F3B) & 0xFFFFFFFF;
  x = x ^ (x >> 16);
  return (x & 0xFFFFFF) / 0x1000000;
}

double _round(double v) => (v * 10).roundToDouble() / 10;
