import 'dart:ui' show Locale;

import 'package:ai_usage_monitor/app/providers.dart';
import 'package:ai_usage_monitor/core/providers/provider_id.dart';
import 'package:ai_usage_monitor/core/settings/app_settings.dart';
import 'package:ai_usage_monitor/core/usage/models.dart';
import 'package:ai_usage_monitor/core/usage/pace_calculator.dart';
import 'package:ai_usage_monitor/core/usage/usage_repository.dart';
import 'package:ai_usage_monitor/core/widget_bridge/widget_bridge.dart';
import 'package:ai_usage_monitor/features/home/home_controller.dart';
import 'package:ai_usage_monitor/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _pace = Pace(status: PaceStatus.unknown, elapsed: 0);

WindowView _window(WindowKind kind, String key, double used, {Duration length = const Duration(hours: 5)}) =>
    WindowView(UsageWindow(key: key, kind: kind, usedPercent: used, length: length), _pace);

/// A service that is connected but has numbers only once [loadedAfter]
/// refreshes have run (0 = the login page's own read already worked).
class LoginRepository extends Fake implements UsageRepository {
  LoginRepository(this.loadedAfter);
  final int loadedAfter;
  int refreshes = 0;
  final throttleIgnored = <bool>[];

  @override
  Future<ProviderView> view(ProviderId p, {DateTime? now}) async => ProviderView(
        provider: p,
        connected: true,
        windows: refreshes >= loadedAfter ? [_window(WindowKind.rolling, 'rolling:grok-4-auto', 0)] : const [],
      );

  @override
  Future<RefreshOutcome> refresh(ProviderId p, {
    bool foreground = false, bool ignoreThrottle = false,
    dynamic loginTransport,
  }) async {
    refreshes++;
    throttleIgnored.add(ignoreThrottle);
    return const RefreshOutcome(RefreshStatus.ok);
  }
}

Future<ProviderContainer> _container(LoginRepository repo) async {
  SharedPreferences.setMockInitialValues({});
  final store = SettingsStore(await SharedPreferences.getInstance());
  final container = ProviderContainer(overrides: [
    repositoryProvider.overrideWithValue(repo),
    settingsStoreProvider.overrideWithValue(store),
  ]);
  addTearDown(container.dispose);
  final subscription = container.listen(homeProvider, (_, _) {});
  addTearDown(subscription.close);
  await container.read(homeProvider.future);
  return container;
}

void main() {
  test('after login: no numbers yet, so it asks again right away (ignoring the 10 s limit)', () async {
    final repo = LoginRepository(1);
    final container = await _container(repo);
    await container.read(homeProvider.notifier).afterLogin(ProviderId.grok);
    expect(repo.refreshes, 1);
    expect(repo.throttleIgnored, [true]);
    expect(container.read(homeProvider).value![ProviderId.grok]!.windows, isNotEmpty);
  });

  test('after login: numbers already there, so nothing more is requested', () async {
    final repo = LoginRepository(0);
    final container = await _container(repo);
    await container.read(homeProvider.notifier).afterLogin(ProviderId.grok);
    expect(repo.refreshes, 0);
  });

  test('status setting is off by default and survives a save', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SettingsStore(await SharedPreferences.getInstance());
    expect(store.load().statusNotification, isFalse);
    await store.save(store.load().copyWith(statusNotification: true));
    expect(store.load().statusNotification, isTrue);
  });

  group('display data for widgets and the usage notification', () {
    final l = lookupAppLocalizations(const Locale('ko'));
    final now = DateTime(2026, 12, 13, 9);

    test('a service without 5-hour/weekly limits (Grok) still gets a row', () {
      final data = WidgetBridge.buildData(
        ProviderView(
          provider: ProviderId.grok,
          connected: true,
          windows: [_window(WindowKind.rolling, 'rolling:grok-4-auto', 25, length: const Duration(hours: 24))],
        ),
        l, 'ko', now,
      );
      final rows = data['rows'] as List;
      expect(rows, hasLength(1));
      expect((rows.single as Map)['label'], '24시간 한도');
      expect((rows.single as Map)['pctText'], '25%');
    });

    test('5-hour and weekly still come first; model limits stay out', () {
      final data = WidgetBridge.buildData(
        ProviderView(
          provider: ProviderId.claude,
          connected: true,
          windows: [
            _window(WindowKind.weeklyModel, 'weekly_model:Fable', 90),
            _window(WindowKind.fiveHour, 'five_hour', 0),
            _window(WindowKind.weekly, 'weekly', 78, length: const Duration(days: 7)),
          ],
        ),
        l, 'ko', now,
      );
      final labels = [for (final r in data['rows'] as List) (r as Map)['label']];
      expect(labels, ['5시간', '주간']);
    });
  });
}
