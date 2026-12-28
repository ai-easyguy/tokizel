import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';
import '../usage/models.dart';
import '../usage/pace_calculator.dart';

String fmtPct(double v) {
  if (v > 0 && v < 1) return '<1';
  return v.round().clamp(0, 999).toString();
}

String fmtClock(DateTime t, String locale) => DateFormat('HH:mm', locale).format(t.toLocal());

/// Within 24h: `22:30`; later: `일 03:00` (PRD §4.4).
String fmtResetTime(DateTime reset, DateTime now, String locale) {
  final local = reset.toLocal();
  if (reset.difference(now) <= const Duration(hours: 24)) {
    return DateFormat('HH:mm', locale).format(local);
  }
  return DateFormat('E HH:mm', locale).format(local);
}

String windowLabel(AppLocalizations l, UsageWindow w) => switch (w.kind) {
      WindowKind.fiveHour => l.fiveHourLimit,
      WindowKind.weekly => l.weeklyLimit,
      WindowKind.weeklyModel => w.allowancePercent != null
          ? l.modelLimitShare(w.modelName ?? '', fmtPct(w.allowancePercent!))
          : l.modelLimit(w.modelName ?? ''),
      WindowKind.rolling => w.length.inHours > 0 ? l.rollingLimit(w.length.inHours.toString()) : l.otherLimit,
      WindowKind.other => l.otherLimit,
    };

String shortWindowLabel(AppLocalizations l, UsageWindow w) => switch (w.kind) {
      WindowKind.fiveHour => l.widgetFiveHour,
      WindowKind.weekly => l.widgetWeekly,
      WindowKind.weeklyModel => w.modelName ?? l.otherLimit,
      WindowKind.rolling => windowLabel(l, w),
      WindowKind.other => l.otherLimit,
    };

String levelLabel(AppLocalizations l, UsageLevel level) => switch (level) {
      UsageLevel.ok => l.levelOk,
      UsageLevel.mid => l.levelMid,
      UsageLevel.warn => l.levelWarn,
      UsageLevel.danger => l.levelDanger,
    };

/// The speed line under a bar, or null when there is nothing to say yet.
String? paceLabel(AppLocalizations l, Pace pace, UsageWindow w, DateTime now, String locale) {
  switch (pace.status) {
    case PaceStatus.unknown:
      return null;
    case PaceStatus.slow:
      return l.paceSlow;
    case PaceStatus.onTrack:
      return l.paceOnTrack;
    case PaceStatus.fast:
      return l.paceFast;
    case PaceStatus.willRunOut:
      return l.paceRunOut(fmtResetTime(pace.runOutAt!, now, locale));
    case PaceStatus.exhausted:
      return w.resetsAt == null ? l.exhaustedNoTime : l.exhausted(fmtResetTime(w.resetsAt!, now, locale));
  }
}
