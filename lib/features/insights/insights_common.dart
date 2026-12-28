import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/db/usage_db.dart';
import '../../core/providers/provider_id.dart';
import '../../core/usage/usage_analytics.dart';
import '../../l10n/app_localizations.dart';
import '../home/demo_data.dart';
import '../home/home_controller.dart';

/// Stored readings of the two main limits of one service.
class ProviderHistory {
  const ProviderHistory({this.fiveHour = const [], this.weekly = const []});
  final List<HistoryPoint> fiveHour, weekly;
}

/// Local history for the Patterns and History tabs (PRD §10). Reads the
/// phone's database only — no extra request to the service — and reloads
/// whenever the home data changes (refresh, login, logout).
final historyProvider = FutureProvider.family<ProviderHistory, ProviderId>((ref, p) async {
  ref.watch(homeProvider);
  if (ref.watch(settingsProvider.select((s) => s.demoMode))) {
    final demo = demoHistory(p, DateTime.now());
    return ProviderHistory(fiveHour: demo.fiveHour, weekly: demo.weekly);
  }
  final repo = ref.read(repositoryProvider);
  final since = DateTime.now().subtract(UsageDb.retention);
  return ProviderHistory(
    fiveHour: await repo.history(p, 'five_hour', since),
    weekly: await repo.history(p, 'weekly', since),
  );
});

/// The two largest units: "53분", "2시간 53분", "3일 4시간".
String fmtDuration(AppLocalizations l, Duration d) {
  final minutes = d.inMinutes < 0 ? 0 : d.inMinutes;
  if (minutes < 60) return l.durMinutes('$minutes');
  final hours = minutes ~/ 60;
  if (hours < 24) {
    final m = minutes % 60;
    return m == 0 ? l.durHours('$hours') : l.durHoursMinutes('$hours', '$m');
  }
  final days = hours ~/ 24, h = hours % 24;
  return h == 0 ? l.durDays('$days') : l.durDaysHours('$days', '$h');
}

/// One decimal under 10, whole numbers from 10: 0.4, 3.2, 12.
String fmtAmount(double v) {
  if (v > 0 && v < 0.1) return '<0.1';
  if (v >= 9.95) return v.round().toString();
  final s = v.toStringAsFixed(1);
  return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
}

/// Weekday name, 0 = Monday.
String weekdayName(int index, String locale, {bool full = false}) {
  final day = DateTime(2024, 1, 1 + index); // 1 Jan 2024 was a Monday
  return (full ? DateFormat.EEEE(locale) : DateFormat.E(locale)).format(day);
}

class InsightCard extends StatelessWidget {
  const InsightCard({super.key, this.title, this.trailing, required this.child});
  final String? title;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title!,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.text),
                    ),
                  ),
                  ?trailing,
                ],
              ),
              const SizedBox(height: 14),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

/// "Not enough yet" and similar: says what is missing instead of showing
/// made-up numbers.
class EmptyNote extends StatelessWidget {
  const EmptyNote({super.key, required this.icon, required this.title, this.body});
  final IconData icon;
  final String title;
  final String? body;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 28, color: c.subtext),
            const SizedBox(height: 12),
            Text(title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: c.text)),
            if (body != null) ...[
              const SizedBox(height: 6),
              Text(body!, style: TextStyle(fontSize: 14, color: c.subtext)),
            ],
          ],
        ),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
      );
}
