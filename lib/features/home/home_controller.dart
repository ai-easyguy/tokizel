import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/providers/provider_id.dart';
import '../../core/usage/usage_repository.dart';
import 'demo_data.dart';

/// Holds the latest view of every service for the home screen.
class HomeController extends AsyncNotifier<Map<ProviderId, ProviderView>> {
  final _inFlight = <ProviderId, Future<RefreshOutcome>>{};
  UsageRepository get _repo => ref.read(repositoryProvider);
  bool get _demo => ref.read(settingsProvider).demoMode;

  @override
  Future<Map<ProviderId, ProviderView>> build() =>
      _load(ref.watch(settingsProvider.select((s) => s.demoMode)));

  /// Demo mode shows sample numbers and touches nothing real (F18).
  Future<Map<ProviderId, ProviderView>> _load(bool demo) async {
    if (demo) {
      final now = DateTime.now();
      return {for (final p in ProviderId.values) p: demoView(p, now)};
    }
    return {for (final p in ProviderId.values) p: await _repo.view(p)};
  }

  Future<void> reload(ProviderId p) async {
    if (_demo) return;
    final v = await _repo.view(p);
    final current = state.value ?? {};
    state = AsyncData({...current, p: v});
  }

  Future<void> reloadAll() async {
    state = AsyncData(await _load(_demo));
  }

  /// Pull-to-refresh / ↻ / app resume. The repository throttles to 10 s.
  Future<RefreshOutcome> refresh(ProviderId p) {
    if (_demo) return Future.value(const RefreshOutcome(RefreshStatus.ok));
    return _inFlight[p] ??= _refresh(p).whenComplete(() { _inFlight.remove(p); });
  }

  Future<RefreshOutcome> _refresh(ProviderId p) async {
    final outcome = await _repo.refresh(p, foreground: true);
    await reload(p);
    return outcome;
  }

  /// Right after sign-in. The first read happens inside the login page and can
  /// miss while that page is still settling; ask again so the numbers show
  /// without the user having to refresh.
  Future<void> afterLogin(ProviderId p) async {
    if (_demo) return;
    await reload(p);
    for (var attempt = 0; attempt < 2; attempt++) {
      final v = state.value?[p];
      if (v == null || !v.connected || v.windows.isNotEmpty) return;
      if (attempt > 0) await Future<void>.delayed(const Duration(seconds: 2));
      await _repo.refresh(p, foreground: true, ignoreThrottle: true);
      await reload(p);
    }
  }

  /// Services on screen only: hidden experimental ones are left alone.
  Future<void> refreshConnected() async {
    if (_demo) return;
    final experimental = ref.read(settingsProvider).experimental;
    final connected = await _repo.connectedProviders();
    await Future.wait(connected.where((p) => experimental || !p.experimental).map(refresh));
  }

  Future<void> disconnect(ProviderId p) async {
    if (_demo) return;
    await _repo.disconnect(p);
    await reload(p);
  }
}

final homeProvider =
    AsyncNotifierProvider<HomeController, Map<ProviderId, ProviderView>>(HomeController.new);
