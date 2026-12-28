import 'dart:async';

import 'package:ai_usage_monitor/app/providers.dart';
import 'package:ai_usage_monitor/core/providers/provider_id.dart';
import 'package:ai_usage_monitor/core/settings/app_settings.dart';
import 'package:ai_usage_monitor/core/usage/usage_repository.dart';
import 'package:ai_usage_monitor/features/home/home_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PendingRepository extends Fake implements UsageRepository {
  final pending = <ProviderId, Completer<RefreshOutcome>>{};
  int calls = 0;
  int views = 0;

  @override
  Future<ProviderView> view(ProviderId p, {DateTime? now}) async {
    views++;
    return ProviderView(provider: p, connected: true);
  }

  @override
  Future<List<ProviderId>> connectedProviders() async => ProviderId.values;

  @override
  Future<RefreshOutcome> refresh(ProviderId p, {
    bool foreground = false, bool ignoreThrottle = false,
    dynamic loginTransport,
  }) {
    calls++;
    return (pending[p] = Completer<RefreshOutcome>()).future;
  }
}

Future<ProviderContainer> containerFor(PendingRepository repo, Map<String, Object> prefs) async {
  SharedPreferences.setMockInitialValues(prefs);
  final store = SettingsStore(await SharedPreferences.getInstance());
  final container = ProviderContainer(overrides: [
    repositoryProvider.overrideWithValue(repo),
    settingsStoreProvider.overrideWithValue(store),
  ]);
  addTearDown(container.dispose);
  final subscription = container.listen(homeProvider, (_, _) {});
  addTearDown(subscription.close);
  return container;
}

void main() {
  test('services on screen start without waiting; manual refresh joins pending work', () async {
    final repo = PendingRepository();
    final container = await containerFor(repo, {'settings.showGeminiGrok': false});
    await container.read(homeProvider.future);
    final controller = container.read(homeProvider.notifier);
    final all = controller.refreshConnected();
    await Future<void>.delayed(Duration.zero);
    // Hidden in Settings: Gemini and Grok are left alone.
    expect(repo.pending.keys.toSet(), {ProviderId.claude, ProviderId.chatgpt});
    final manual = controller.refresh(ProviderId.chatgpt);
    expect(repo.calls, 2);
    repo.pending[ProviderId.chatgpt]!.complete(const RefreshOutcome(RefreshStatus.ok));
    expect((await manual).status, RefreshStatus.ok);
    repo.pending[ProviderId.claude]!.complete(const RefreshOutcome(RefreshStatus.ok));
    await all;
    expect(container.read(homeProvider).value!.length, ProviderId.values.length);

    final retry = controller.refresh(ProviderId.chatgpt);
    expect(repo.calls, 3);
    repo.pending[ProviderId.chatgpt]!.completeError(StateError('test failure'));
    await expectLater(retry, throwsStateError);
    final next = controller.refresh(ProviderId.chatgpt);
    expect(repo.calls, 4);
    repo.pending[ProviderId.chatgpt]!.complete(const RefreshOutcome(RefreshStatus.ok));
    await next;
  });

  test('Gemini and Grok are on by default, also after an update from an older version', () async {
    final repo = PendingRepository();
    final container = await containerFor(repo, {'settings.experimental': false});
    await container.read(homeProvider.future);
    unawaited(container.read(homeProvider.notifier).refreshConnected());
    await Future<void>.delayed(Duration.zero);
    expect(repo.pending.keys.toSet(), ProviderId.values.toSet());
  });

  test('demo mode (F18): sample views, and nothing real is asked or changed', () async {
    final repo = PendingRepository();
    final container = await containerFor(repo, {'settings.demoMode': true});
    final views = await container.read(homeProvider.future);
    expect(repo.views, 0);
    for (final p in ProviderId.values) {
      expect(views[p]!.connected, isTrue, reason: p.name);
      expect(views[p]!.windows, isNotEmpty, reason: p.name);
    }
    final controller = container.read(homeProvider.notifier);
    expect((await controller.refresh(ProviderId.claude)).status, RefreshStatus.ok);
    await controller.refreshConnected();
    await controller.disconnect(ProviderId.claude);
    expect(repo.calls, 0);

    // Turning demo off goes back to the real data.
    await container.read(settingsProvider.notifier).update((s) => s.copyWith(demoMode: false));
    await container.read(homeProvider.future);
    expect(repo.views, ProviderId.values.length);
  });
}
