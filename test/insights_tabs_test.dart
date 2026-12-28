import 'package:ai_usage_monitor/app/theme.dart';
import 'package:ai_usage_monitor/core/usage/usage_analytics.dart';
import 'package:ai_usage_monitor/features/insights/history_tab.dart';
import 'package:ai_usage_monitor/features/insights/insights_common.dart';
import 'package:ai_usage_monitor/features/insights/patterns_tab.dart';
import 'package:ai_usage_monitor/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

/// PRD §10.5: the History and Patterns tabs are drawn with history and without, in both
/// languages and themes, on a small phone — catches overflow and missing text.
void main() {
  setUpAll(() async {
    await initializeDateFormatting('ko');
    await initializeDateFormatting('en');
  });

  final now = DateTime(2026, 12, 12, 12); // a Saturday

  const fiveHours = Duration(hours: 5), week = Duration(days: 7);

  /// Three weeks of readings every 30 minutes: used 10:00–18:00, more on
  /// weekdays; the weekly limit resets on Mondays at 09:00.
  ProviderHistory threeWeeks() {
    final weekly = <HistoryPoint>[], five = <HistoryPoint>[];
    final start = now.subtract(const Duration(days: 21));
    final anchor = DateTime(2026, 11, 16, 9); // a Monday
    var weekUsed = 0.0, fiveUsed = 0.0;
    DateTime? weekReset, fiveReset;
    for (var t = start; !t.isAfter(now); t = t.add(const Duration(minutes: 30))) {
      final sinceAnchor = t.difference(anchor);
      final nextWeek = anchor.add(Duration(days: 7 * (sinceAnchor.inDays ~/ 7 + 1)));
      final nextFive = anchor.add(Duration(hours: 5 * (sinceAnchor.inHours ~/ 5 + 1)));
      if (weekReset != nextWeek) {
        weekReset = nextWeek;
        weekUsed = 0;
      }
      if (fiveReset != nextFive) {
        fiveReset = nextFive;
        fiveUsed = 0;
      }
      if (t.hour >= 10 && t.hour < 18) {
        final step = t.weekday >= 6 ? 0.2 : 0.6;
        weekUsed += step;
        fiveUsed += step * 6;
      }
      weekly.add(HistoryPoint(t, weekUsed, weekReset));
      five.add(HistoryPoint(t, fiveUsed.clamp(0, 100).toDouble(), fiveReset));
    }
    return ProviderHistory(fiveHour: five, weekly: weekly);
  }

  final history = threeWeeks();

  Future<void> pump(WidgetTester tester, Locale locale, Brightness b, Widget child) async {
    tester.view.physicalSize = const Size(360 * 3, 740 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      locale: locale,
      theme: buildTheme(b),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: child),
      ),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  for (final locale in const [Locale('ko'), Locale('en')]) {
    final l = lookupAppLocalizations(locale);
    for (final b in Brightness.values) {
      final name = '${locale.languageCode} ${b.name}';


      testWidgets('Patterns $name', (tester) async {
        await pump(tester, locale, b, PatternsTab(points: history.weekly, limitLabel: l.weeklyLimit));
        expect(tester.takeException(), isNull);
        expect(find.text(l.patternsSummary), findsOneWidget);
        expect(find.text(l.patternsPeak), findsOneWidget);
        expect(find.text(l.patternsWeekend), findsOneWidget);
        expect(find.text(l.patternsBusiestDay), findsOneWidget);
        expect(find.text(l.patternsHeatmapHint), findsOneWidget);

        // Tapping a cell replaces the hint with that cell's value.
        await tap(tester, find.byKey(const Key('heatmap')));
        expect(tester.takeException(), isNull);
        expect(find.text(l.patternsHeatmapHint), findsNothing);
      });

      testWidgets('Patterns without history $name', (tester) async {
        await pump(tester, locale, b, PatternsTab(points: const [], limitLabel: l.weeklyLimit));
        expect(tester.takeException(), isNull);
        expect(find.text(l.patternsNeedMore), findsOneWidget);
        expect(find.text(l.patternsSummary), findsNothing);
      });

      testWidgets('History $name', (tester) async {
        await pump(
          tester,
          locale,
          b,
          HistoryTab(history: history, fiveHourLength: fiveHours, weeklyLength: week, now: now),
        );
        expect(tester.takeException(), isNull);
        expect(find.text(l.historyTrend), findsOneWidget);
        expect(find.text(l.historyAccuracyLead5h), findsOneWidget);
        expect(find.text(l.historyAccuracyLeadWeek), findsOneWidget);
        expect(find.text(l.historyOngoing), findsOneWidget);
        expect(find.text(l.historyNoData), findsNothing);

        for (final range in [l.range7d, l.range30d, l.range24h]) {
          await tap(tester, find.text(range));
          expect(tester.takeException(), isNull);
        }
      });

      testWidgets('History without history $name', (tester) async {
        await pump(
          tester,
          locale,
          b,
          HistoryTab(history: const ProviderHistory(), fiveHourLength: fiveHours, weeklyLength: week, now: now),
        );
        expect(tester.takeException(), isNull);
        expect(find.text(l.historyNoData), findsOneWidget);
        expect(find.text(l.historyAccuracyNone), findsOneWidget);
        expect(find.text(l.historyCyclesNone), findsOneWidget);
      });
    }
  }
}
