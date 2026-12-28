import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/usage/usage_analytics.dart';
import '../../l10n/app_localizations.dart';
import 'insights_common.dart';

/// "When do I use it most?" (PRD §10.2): summary lines, a weekday × hour
/// grid and a bar per weekday, all from readings already on the phone.
class PatternsTab extends StatefulWidget {
  const PatternsTab({super.key, required this.points, required this.limitLabel});

  /// Readings of the limit the patterns are measured on, oldest first.
  final List<HistoryPoint> points;

  /// Name of that limit for the footnote, e.g. "주간 한도".
  final String limitLabel;

  @override
  State<PatternsTab> createState() => _PatternsTabState();
}

class _PatternsTabState extends State<PatternsTab> {
  late PatternStats _stats = computePatterns(widget.points);
  (int, int)? _selected;

  @override
  void didUpdateWidget(PatternsTab old) {
    super.didUpdateWidget(old);
    if (!identical(old.points, widget.points)) {
      _stats = computePatterns(widget.points);
      _selected = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final locale = Localizations.localeOf(context).languageCode;
    final s = _stats;

    if (!s.enough) {
      return EmptyNote(
        icon: Icons.insights_rounded,
        title: l.patternsNeedMore,
        body: s.spanDays >= PatternStats.minDays
            ? l.patternsNoUse
            : l.patternsNeedMoreBody('${math.max(1, s.spanDays)}'),
      );
    }

    final lines = <(IconData, String, String)>[];
    final peak = s.peakStartHour;
    if (peak != null) {
      lines.add((
        Icons.schedule_rounded,
        l.patternsPeak,
        l.patternsPeakValue('$peak', '${peak + 3}', '${(s.peakShare * 100).round()}'),
      ));
    }
    if (s.weekendDays > 0 && s.workDays > 0) {
      final we = s.weekendDayAverage, wd = s.weekdayDayAverage;
      final String text;
      if (wd <= 0) {
        text = l.patternsWeekendOnly;
      } else if (we <= 0) {
        text = l.patternsWeekdayOnly;
      } else if (we / wd >= 1.2) {
        text = l.patternsWeekendMore(fmtAmount(we / wd));
      } else if (wd / we >= 1.2) {
        text = l.patternsWeekdayMore(fmtAmount(wd / we));
      } else {
        text = l.patternsWeekendSame;
      }
      lines.add((Icons.weekend_outlined, l.patternsWeekend, text));
    }
    final busiest = s.busiestWeekday;
    if (busiest != null) {
      lines.add((
        Icons.event_rounded,
        l.patternsBusiestDay,
        l.patternsBusiestDayValue(
          weekdayName(busiest, locale, full: true),
          fmtAmount(s.weekdayAverage[busiest]),
        ),
      ));
    }

    final sel = _selected;
    final days = [for (var i = 0; i < 7; i++) weekdayName(i, locale)];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InsightCard(
          title: l.patternsSummary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < lines.length; i++) ...[
                if (i > 0) const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(lines[i].$1, size: 20, color: c.accent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(lines[i].$2, style: TextStyle(fontSize: 13, color: c.subtext)),
                          const SizedBox(height: 2),
                          Text(
                            lines[i].$3,
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.text),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        InsightCard(
          title: l.patternsHeatmap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Heatmap(
                stats: s,
                days: days,
                selected: sel,
                onSelect: (row, hour) => setState(() => _selected = (row, hour)),
              ),
              const SizedBox(height: 10),
              Text(
                sel == null
                    ? l.patternsHeatmapHint
                    : l.patternsCell(days[sel.$1], '${sel.$2}', fmtAmount(s.grid[sel.$1][sel.$2])),
                style: TextStyle(
                  fontSize: 13,
                  color: sel == null ? c.subtext : c.text,
                  fontWeight: sel == null ? FontWeight.w400 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        InsightCard(
          title: l.patternsDaily,
          child: _WeekdayBars(stats: s, days: days),
        ),
        const SizedBox(height: 12),
        Text(
          l.patternsBasis(widget.limitLabel, '${s.spanDays}'),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: c.subtext),
        ),
      ],
    );
  }
}

class _Heatmap extends StatelessWidget {
  const _Heatmap({required this.stats, required this.days, required this.selected, required this.onSelect});
  final PatternStats stats;
  final List<String> days;
  final (int, int)? selected;
  final void Function(int row, int hour) onSelect;

  static const _labelW = 30.0, _axisH = 16.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LayoutBuilder(
      builder: (context, box) {
        final cellW = (box.maxWidth - _labelW) / 24;
        final cellH = (cellW * 1.5).clamp(14.0, 28.0);
        return GestureDetector(
          key: const Key('heatmap'),
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) {
            final hour = ((d.localPosition.dx - _labelW) / cellW).floor();
            final row = ((d.localPosition.dy - _axisH) / cellH).floor();
            if (hour < 0 || hour > 23 || row < 0 || row > 6) return;
            onSelect(row, hour);
          },
          child: CustomPaint(
            size: Size(box.maxWidth, _axisH + cellH * 7),
            painter: _HeatmapPainter(
              grid: stats.grid,
              max: stats.maxCell,
              days: days,
              selected: selected,
              empty: c.track,
              full: c.accent,
              label: DefaultTextStyle.of(context).style.copyWith(fontSize: 10, color: c.subtext),
              outline: c.text,
              labelW: _labelW,
              axisH: _axisH,
              cellW: cellW,
              cellH: cellH,
            ),
          ),
        );
      },
    );
  }
}

class _HeatmapPainter extends CustomPainter {
  _HeatmapPainter({
    required this.grid,
    required this.max,
    required this.days,
    required this.selected,
    required this.empty,
    required this.full,
    required this.label,
    required this.outline,
    required this.labelW,
    required this.axisH,
    required this.cellW,
    required this.cellH,
  });

  final List<List<double>> grid;
  final double max;
  final List<String> days;
  final (int, int)? selected;
  final Color empty, full, outline;
  final TextStyle label;
  final double labelW, axisH, cellW, cellH;

  void _text(Canvas canvas, String s, Offset at, {double? centerWidth}) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: label),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final dx = centerWidth == null ? at.dx : at.dx + (centerWidth - tp.width) / 2;
    tp.paint(canvas, Offset(dx, at.dy));
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final h in const [0, 6, 12, 18]) {
      _text(canvas, '$h', Offset(labelW + h * cellW, 0));
    }
    final paint = Paint();
    for (var row = 0; row < 7; row++) {
      final top = axisH + row * cellH;
      _text(canvas, days[row], Offset(0, top + (cellH - 12) / 2));
      for (var h = 0; h < 24; h++) {
        final v = grid[row][h];
        // Square root: small amounts stay visible next to one busy hour.
        paint.color = v <= 0 || max <= 0 ? empty : Color.lerp(empty, full, math.sqrt(v / max).clamp(0.15, 1.0))!;
        final rect = Rect.fromLTWH(labelW + h * cellW + 0.75, top + 0.75, cellW - 1.5, cellH - 1.5);
        canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(2.5)), paint);
      }
    }
    final sel = selected;
    if (sel != null) {
      final rect = Rect.fromLTWH(labelW + sel.$2 * cellW, axisH + sel.$1 * cellH, cellW, cellH);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(3)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = outline,
      );
    }
  }

  @override
  bool shouldRepaint(_HeatmapPainter old) =>
      !identical(old.grid, grid) ||
      old.selected != selected ||
      old.cellW != cellW ||
      old.full != full ||
      old.empty != empty ||
      old.label != label;
}

class _WeekdayBars extends StatelessWidget {
  const _WeekdayBars({required this.stats, required this.days});
  final PatternStats stats;
  final List<String> days;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final top = stats.weekdayAverage.fold(0.0, math.max);
    return SizedBox(
      height: 132,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < 7; i++)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    fmtAmount(stats.weekdayAverage[i]),
                    maxLines: 1,
                    style: TextStyle(fontSize: 11, color: c.subtext),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    height: top <= 0 ? 2 : math.max(2, 84 * stats.weekdayAverage[i] / top),
                    margin: const EdgeInsets.symmetric(horizontal: 7),
                    decoration: BoxDecoration(
                      color: i == stats.busiestWeekday ? c.accent : c.accent.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(days[i], maxLines: 1, style: TextStyle(fontSize: 12, color: c.subtext)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
