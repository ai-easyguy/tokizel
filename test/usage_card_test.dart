import 'dart:convert';
import 'dart:io';

import 'package:ai_usage_monitor/app/theme.dart';
import 'package:ai_usage_monitor/core/providers/claude_adapter.dart';
import 'package:ai_usage_monitor/core/providers/provider_id.dart';
import 'package:ai_usage_monitor/core/remote_config/remote_config.dart';
import 'package:ai_usage_monitor/core/usage/pace_calculator.dart';
import 'package:ai_usage_monitor/core/usage/usage_repository.dart';
import 'package:ai_usage_monitor/features/home/usage_card.dart';
import 'package:ai_usage_monitor/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

/// Renders the home card from the real (masked) Claude response, in both
/// languages and themes, on a small phone — catches overflow and missing strings.
void main() {
  setUpAll(() async {
    await initializeDateFormatting('ko');
    await initializeDateFormatting('en');
  });

  final config = RemoteConfig.tryParse(File('assets/default_config.json').readAsStringSync())!;
  final json = jsonDecode(File('test/fixtures/claude_usage.json').readAsStringSync());
  final now = DateTime.utc(2026, 12, 11, 15, 10);
  final snap = ClaudeAdapter.parseUsage(json, config.of(ProviderId.claude), planLabel: 'Claude Max 5x', now: now);
  final view = ProviderView(
    provider: ProviderId.claude,
    connected: true,
    planLabel: snap.planLabel,
    windows: [for (final w in snap.windows) WindowView(w, computePace(w, now, const []))],
    lastSuccessAt: now,
  );

  for (final locale in const [Locale('ko'), Locale('en')]) {
    for (final b in Brightness.values) {
      testWidgets('UsageCard ${locale.languageCode} ${b.name}', (tester) async {
        tester.view.physicalSize = const Size(360 * 3, 740 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(MaterialApp(
          locale: locale,
          theme: buildTheme(b),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: SingleChildScrollView(child: UsageCard(view: view, now: now))),
        ));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.textContaining('Fable'), findsOneWidget);
        expect(find.textContaining('50'), findsWidgets); // "최대 50%"
      });
    }
  }
}
