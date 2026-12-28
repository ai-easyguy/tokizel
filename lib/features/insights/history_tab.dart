import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/usage/pace_calculator.dart';
import '../../core/usage/usage_analytics.dart';
import '../../core/util/format.dart';
import '../../l10n/app_localizations.dart';
import 'insights_common.dart';

enum _Range { day, week, month }

/// "How has it been so far?" (PRD §10.2): a trend chart, how well past
/// forecasts held, and one line per weekly period.
class HistoryTab extends StatefulWidget {
  const HistoryTab({
    super.key,
    required this.history,
    required this.fiveHourLength,
    required this.weeklyLength,
    required this.now,
  });

  final ProviderHistory history;
  final Duration fiveHourLength, weeklyLength;
  final DateTime now;

  @override
  State<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<HistoryTab> {
  _Range _range = _Range.day;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final locale = Localizations.localeOf(context).languageCode;
    final h = widget.history;
    final now = widget.now;

    final span = switch (_range) {
      _Range.day => const Duration(hours: 24),
      _Range.week => const Duration(days: 7),
      _Range.month => const Duration(days: 30),
    };
    // A hole in the history breaks the line. What counts as a hole grows with
    // the range: an hour is invisible on a 30-day chart.
    final gap = switch (_range) {
      _Range.day => const Duration(hours: 1),
      _Range.week => const Duration(hours: 3),
      _Range.month => const Duration(hours: 12),
    };
    final from = now.subtract(span);
    List<HistoryPoint> inRange(List<HistoryPoint> pts) => [
          for (final p in pts)
            if (!p.at.isBefore(from) && !p.at.isAfter(now)) p,
        ];
    final five = inRange(h.fiveHour), week = inRange(h.weekly);
    final fiveColor = c.mid, weekColor = c.warn;

    final axis = DateFormat(_range == _Range.day ? 'HH:mm' : 'M/d', locale);
    final mid = from.add(Duration(seconds: span.inSeconds ~/ 2));

    final acc5 = forecastAccuracy(h.fiveHour, widget.fiveHourLength, const Duration(hours: 2), now);
    final accWeek = forecastAccuracy(h.weekly, widget.weeklyLength, const Duration(days: 1), now);
    final cycles = computeCycles(h.weekly, widget.weeklyLength, now).take(6).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<_Range>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(value: _Range.day, label: Text(l.range24h)),
            ButtonSegment(value: _Range.week, label: Text(l.range7d)),
            ButtonSegment(value: _Range.month, label: Text(l.range30d)),
          ],
          selected: {_range},
          onSelectionChanged: (s) => setState(() => _range = s.first),
          style: SegmentedButton.styleFrom(
            backgroundColor: c.card,
            foregroundColor: c.subtext,
            selectedBackgroundColor: c.accent,
            selectedForegroundColor: c.onAccent,
            side: BorderSide(color: c.track),
            textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 12),
        InsightCard(
          title: l.historyTrend,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _Legend(color: fiveColor, label: l.widgetFiveHour),
                  const SizedBox(width: 16),
                  _Legend(color: weekColor, label: l.widgetWeekly),
                ],
              ),
              const SizedBox(height: 12),
              if (five.isEmpty && week.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 36),
                  child: Text(
                    l.historyNoData,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: c.subtext),
                  ),
                )
              else
                SizedBox(
                  height: 180,
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: _TrendPainter(
                      series: [(week, weekColor), (five, fiveColor)],
                      from: from,
                      to: now,
                      gap: gap,
                      grid: c.track,
                      label: DefaultTextStyle.of(context).style.copyWith(fontSize: 10, color: c.subtext),
                      xLabels: [axis.format(from.toLocal()), axis.format(mid.toLocal()), axis.format(now.toLocal())],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        InsightCard(
          title: l.historyAccuracy,
          child: acc5.isEmpty && accWeek.isEmpty
              ? Text(l.historyAccuracyNone, style: TextStyle(fontSize: 14, color: c.subtext))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (acc5.isNotEmpty) _Accuracy(title: l.historyAccuracyLead5h, records: acc5),
                    if (acc5.isNotEmpty && accWeek.isNotEmpty) const SizedBox(height: 16),
                    if (accWeek.isNotEmpty) _Accuracy(title: l.historyAccuracyLeadWeek, records: accWeek),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        InsightCard(
          title: l.historyCycles,
          child: cycles.isEmpty
              ? Text(l.historyCyclesNone, style: TextStyle(fontSize: 14, color: c.subtext))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < cycles.length; i++) ...[
                      if (i > 0) const SizedBox(height: 16),
                      _CycleRow(cycle: cycles[i]),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: 12),
        Text(
          l.historyLocalNote,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: c.subtext),
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 14, height: 4, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontSize: 12, color: context.colors.subtext)),
        ],
      );
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.series,
    required this.from,
    required this.to,
    required this.gap,
    required this.grid,
    required this.label,
    required this.xLabels,
  });

  final List<(List<HistoryPoint>, Color)> series;
  final DateTime from, to;
  final Duration gap;
  final Color grid;
  final TextStyle label;

  /// Start, middle, end.
  final List<String> xLabels;

  static const _left = 30.0, _bottom = 20.0, _top = 6.0;

  TextPainter _tp(String s) => TextPainter(
        text: TextSpan(text: s, style: label),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width - _left, h = size.height - _bottom - _top;
    final total = to.difference(from).inMilliseconds;
    if (w <= 0 || h <= 0 || total <= 0) return;
    double x(DateTime t) => _left + w * t.difference(from).inMilliseconds / total;
    double y(double v) => _top + h * (1 - v.clamp(0.0, 100.0) / 100);

    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (final v in const [0, 50, 100]) {
      final yy = y(v.toDouble());
      canvas.drawLine(Offset(_left, yy), Offset(size.width, yy), gridPaint);
      final tp = _tp('$v');
      tp.paint(canvas, Offset(_left - 6 - tp.width, yy - tp.height / 2));
    }

    final labelY = size.height - _bottom + 6;
    final first = _tp(xLabels[0]), middle = _tp(xLabels[1]), last = _tp(xLabels[2]);
    first.paint(canvas, Offset(_left, labelY));
    middle.paint(canvas, Offset(_left + (w - middle.width) / 2, labelY));
    last.paint(canvas, Offset(size.width - last.width, labelY));

    for (final (points, color) in series) {
      final line = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round;
      for (final run in splitByGap(points, gap)) {
        if (run.length == 1) {
          canvas.drawCircle(Offset(x(run.first.at), y(run.first.usedPercent)), 2, Paint()..color = color);
          continue;
        }
        final path = Path()..moveTo(x(run.first.at), y(run.first.usedPercent));
        for (final p in run.skip(1)) {
          path.lineTo(x(p.at), y(p.usedPercent));
        }
        canvas.drawPath(path, line);
      }
    }
  }

  @override
  bool shouldRepaint(_TrendPainter old) => true;
}

class _Accuracy extends StatelessWidget {
  const _Accuracy({required this.title, required this.records});
  final String title;
  final List<AccuracyRecord> records;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final locale = Localizations.localeOf(context).languageCode;
    final when = DateFormat('M/d HH:mm', locale);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: TextStyle(fontSize: 13, color: c.subtext)),
        const SizedBox(height: 2),
        Text(
          l.historyAccuracyMean(fmtAmount(meanAbsoluteError(records)), '${records.length}'),
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.text),
        ),
        const SizedBox(height: 6),
        for (final r in records.take(3))
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                Text(when.format(r.end.toLocal()), style: TextStyle(fontSize: 13, color: c.subtext)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l.historyAccuracyRow(fmtPct(r.predicted), fmtPct(r.actual)),
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: c.text),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _CycleRow extends StatelessWidget {
  const _CycleRow({required this.cycle});
  final CycleRecord cycle;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final locale = Localizations.localeOf(context).languageCode;
    final date = DateFormat('M/d', locale);
    final start = (cycle.start ?? cycle.firstAt).toLocal();
    final end = (cycle.end ?? cycle.lastAt).toLocal();
    final blocked = cycle.blocked >= const Duration(minutes: 1)
        ? l.historyCycleBlocked(fmtDuration(l, cycle.blocked))
        : l.historyCycleNotBlocked;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              '${date.format(start)} – ${date.format(end)}',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.text),
            ),
            if (!cycle.finished) ...[
              const SizedBox(width: 8),
              StatusChip(label: l.historyOngoing, color: c.accent),
            ],
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: (cycle.peak / 100).clamp(0.0, 1.0),
            minHeight: 6,
            backgroundColor: c.track,
            color: c.forLevel(levelFor(cycle.peak)),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${l.historyCyclePeak(fmtPct(cycle.peak))} · $blocked',
          style: TextStyle(fontSize: 13, color: c.subtext),
        ),
      ],
    );
  }
}
