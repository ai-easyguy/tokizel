import '../usage/models.dart';
import '../usage/pace_calculator.dart';

enum NotifyKind { threshold, reset, logout }

class NotifyEvent {
  const NotifyEvent(this.kind, this.window, this.cycleKey, [this.percent]);
  final NotifyKind kind;

  /// The window it is about (null for logout).
  final UsageWindow? window;

  /// Dedupe key part: one alert per kind, window and cycle (TRD §11).
  final int cycleKey;

  /// For [NotifyKind.threshold]: the level the user chose.
  final int? percent;

  /// Dedupe kind stored in notify_log. Includes the chosen level, so raising
  /// or lowering it mid-cycle can alert once more at the new level.
  String get logKind => kind == NotifyKind.threshold ? 'threshold@$percent' : kind.name;
}

/// Reset times jitter by microseconds between responses; round to 10 minutes
/// so one cycle always maps to one key.
int cycleKeyFor(DateTime? resetsAt) {
  if (resetsAt == null) return 0;
  const step = 10 * 60 * 1000;
  final ms = resetsAt.millisecondsSinceEpoch;
  return ((ms + step ~/ 2) ~/ step) * step;
}

/// Decides which alerts a new snapshot deserves. Dedupe happens in the DB.
List<NotifyEvent> evaluateNotifications({
  required List<UsageWindow> previous,
  required List<UsageWindow> current,
  required bool thresholdEnabled,
  required bool resetEnabled,
  int thresholdPercent = 90,
}) {
  final events = <NotifyEvent>[];
  final prevByKey = {for (final w in previous) w.key: w};
  for (final w in current) {
    if (thresholdEnabled && w.usedPercent >= thresholdPercent) {
      events.add(NotifyEvent(NotifyKind.threshold, w, cycleKeyFor(w.resetsAt), thresholdPercent));
    }
    final prev = prevByKey[w.key];
    if (resetEnabled && prev != null && prev.usedPercent >= 50 && isNewCycle(prev, w)) {
      events.add(NotifyEvent(NotifyKind.reset, w, cycleKeyFor(w.resetsAt)));
    }
  }
  return events;
}
