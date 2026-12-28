import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/usage/models.dart';
import '../../core/usage/pace_calculator.dart';
import '../../core/usage/usage_repository.dart';
import '../../core/util/format.dart';
import '../../l10n/app_localizations.dart';

/// One card with a row per limit (PRD §4.4).
class UsageCard extends StatelessWidget {
  const UsageCard({super.key, required this.view, required this.now});
  final ProviderView view;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < view.windows.length; i++) {
      if (i > 0) rows.add(const SizedBox(height: 22));
      rows.add(_WindowRow(wv: view.windows[i], now: now, stale: view.stale));
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows),
      ),
    );
  }
}

class _WindowRow extends StatelessWidget {
  const _WindowRow({required this.wv, required this.now, required this.stale});
  final WindowView wv;
  final DateTime now;
  final bool stale;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final locale = Localizations.localeOf(context).languageCode;
    final w = wv.window;
    final pace = wv.pace;
    final level = levelFor(w.usedPercent);
    final color = stale ? c.subtext : c.forLevel(level);
    final isModel = w.kind == WindowKind.weeklyModel;
    final speed = paceLabel(l, pace, w, now, locale);

    return Opacity(
      opacity: stale ? 0.6 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  windowLabel(l, w),
                  style: TextStyle(
                    fontSize: isModel ? 14 : 16,
                    fontWeight: FontWeight.w600,
                    color: isModel ? c.subtext : c.text,
                  ),
                ),
              ),
              if (!isModel) ...[
                const SizedBox(width: 8),
                _Chip(label: levelLabel(l, level), color: color),
              ],
              const SizedBox(width: 8),
              const Spacer(),
              Text(
                '${fmtPct(w.usedPercent)}%',
                style: TextStyle(
                  fontSize: isModel ? 18 : 28,
                  fontWeight: FontWeight.w800,
                  color: c.text,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (w.usedPercent / 100).clamp(0.0, 1.0),
              minHeight: isModel ? 6 : 10,
              backgroundColor: c.track,
              color: color,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (w.resetsAt != null) ...[
                Icon(Icons.schedule_rounded, size: 14, color: c.subtext),
                const SizedBox(width: 4),
                // Long English dates ("Resets Fri 6:29 PM") must shrink, not overflow.
                Expanded(
                  child: Text(
                    l.resetAt(fmtResetTime(w.resetsAt!, now, locale)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: c.subtext),
                  ),
                ),
              ] else
                const Spacer(),
              if (pace.projectedPercent != null && pace.status != PaceStatus.exhausted && !isModel) ...[
                const SizedBox(width: 8),
                Text(
                  l.projected(fmtPct(pace.projectedPercent!)),
                  style: TextStyle(fontSize: 13, color: c.subtext, fontWeight: FontWeight.w600),
                ),
              ],
            ],
          ),
          if (speed != null && !isModel) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: c.bg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(Icons.timer_outlined, size: 15, color: color),
                  const SizedBox(width: 6),
                  Expanded(child: Text(speed, style: TextStyle(fontSize: 13, color: c.text))),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.color});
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
