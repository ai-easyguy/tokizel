import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_info.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/notifications/notifier.dart';
import '../../core/providers/provider_id.dart';
import '../../core/usage/models.dart';
import '../../core/usage/usage_repository.dart';
import '../../core/util/format.dart';
import '../../l10n/app_localizations.dart';
import '../insights/history_tab.dart';
import '../insights/insights_common.dart';
import '../insights/patterns_tab.dart';
import '../login/login_screen.dart';
import '../settings/settings_screen.dart';
import 'home_controller.dart';
import 'usage_card.dart';

/// PRD §4.1/4.4: service tabs on top, one usage card per service.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with TickerProviderStateMixin {
  /// Service tabs on screen (Gemini and Grok only with experimental services on).
  late List<ProviderId> _providers;
  late TabController _tabs;
  late final AppLifecycleListener _lifecycle;
  StreamSubscription<Uri?>? _widgetClicks;
  Timer? _clock;
  DateTime _now = DateTime.now();
  final _refreshing = <ProviderId>{};

  /// Bottom tab: 0 now, 1 history, 2 patterns (PRD §10.2).
  int _section = 0;

  @override
  void initState() {
    super.initState();
    _providers = ProviderId.visible(experimental: ref.read(settingsProvider).experimental);
    _tabs = TabController(length: _providers.length, vsync: this);
    _lifecycle = AppLifecycleListener(onResume: _onResume);
    AlertNotifier.tappedProvider.addListener(_onNotificationTap);
    _onNotificationTap();
    if (!Platform.isIOS) {
      HomeWidget.initiallyLaunchedFromHomeWidget().then(_openFromWidget);
      _widgetClicks = HomeWidget.widgetClicked.listen(_openFromWidget);
    }
    // Keep relative texts ("예상", reset times) current while the app is open.
    _clock = Timer.periodic(const Duration(minutes: 1), (_) => setState(() => _now = DateTime.now()));
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshQuietly());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    AlertNotifier.tappedProvider.removeListener(_onNotificationTap);
    _widgetClicks?.cancel();
    _clock?.cancel();
    _tabs.dispose();
    super.dispose();
  }

  /// Rebuilds the service tabs when experimental services are switched on or
  /// off, staying on the same service where possible.
  void _syncTabs(List<ProviderId> next) {
    if (next.join(',') == _providers.join(',')) return;
    final current = _providers[_tabs.index];
    final old = _tabs;
    _providers = next;
    final index = next.indexOf(current);
    _tabs = TabController(length: next.length, vsync: this, initialIndex: index < 0 ? 0 : index);
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  void _goTo(ProviderId p) {
    final i = _providers.indexOf(p);
    if (i >= 0) _tabs.animateTo(i);
  }

  void _onResume() {
    setState(() => _now = DateTime.now());
    _refreshQuietly();
  }

  /// App entry / return: refresh when the last try is over a minute old.
  Future<void> _refreshQuietly() => ref.read(homeProvider.notifier).refreshConnected();

  void _onNotificationTap() {
    final p = AlertNotifier.tappedProvider.value;
    if (p == null) return;
    _goTo(p);
    AlertNotifier.tappedProvider.value = null;
  }

  void _openFromWidget(Uri? uri) {
    final p = ProviderId.tryParse(uri?.queryParameters['provider']);
    if (p != null && mounted) _goTo(p);
  }

  Future<void> _manualRefresh(ProviderId p) async {
    if (_refreshing.contains(p)) return;
    setState(() => _refreshing.add(p));
    try {
      final l = AppLocalizations.of(context);
      final outcome = await ref.read(homeProvider.notifier).refresh(p);
      if (!mounted) return;
      final msg = switch (outcome.status) {
        RefreshStatus.throttled => l.justUpdated,
        RefreshStatus.failed => l.cannotLoad,
        _ => null,
      };
      if (msg != null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(msg), duration: const Duration(seconds: 2)));
      }
    } finally {
      if (mounted) setState(() => _refreshing.remove(p));
    }
  }

  Future<void> _login(ProviderId p) async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => LoginScreen(provider: p)),
    );
    if (ok != true || !mounted) return;
    // Show the numbers at once: if the first read missed, this asks again.
    setState(() => _refreshing.add(p));
    try {
      await ref.read(homeProvider.notifier).afterLogin(p);
    } finally {
      if (mounted) setState(() => _refreshing.remove(p));
    }
  }

  Future<void> _setDemo(bool on) =>
      ref.read(settingsProvider.notifier).update((s) => s.copyWith(demoMode: on));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final settings = ref.watch(settingsProvider);
    _syncTabs(ProviderId.visible(experimental: settings.experimental));
    final views = ref.watch(homeProvider);
    final name = Localizations.localeOf(context).languageCode == 'ko' ? AppInfo.appName : AppInfo.appNameEn;

    return Scaffold(
      appBar: AppBar(
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: l.refresh,
            icon: _refreshing.isNotEmpty
                ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.refresh_rounded),
            onPressed: () => _manualRefresh(_providers[_tabs.index]),
          ),
          IconButton(
            tooltip: l.settings,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () async {
              await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
              await ref.read(homeProvider.notifier).reloadAll();
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Container(
              height: 44,
              decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(14)),
              child: TabBar(
                controller: _tabs,
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                indicator: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(12)),
                indicatorPadding: const EdgeInsets.all(4),
                labelColor: c.onAccent,
                unselectedLabelColor: c.subtext,
                labelPadding: EdgeInsets.zero,
                labelStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: _providers.length > 2 ? 14 : 15),
                tabs: [for (final p in _providers) Tab(text: p.displayName)],
              ),
            ),
          ),
        ),
      ),
      body: views.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(l.cannotLoad)),
        data: (map) => TabBarView(
          controller: _tabs,
          children: [
            for (final p in _providers)
              _ProviderPage(
                // A new list per bottom tab, so each starts at the top.
                key: ValueKey('${p.name}-$_section'),
                section: _section,
                view: map[p]!,
                now: _now,
                demo: settings.demoMode,
                onRefresh: () => _manualRefresh(p),
                onLogin: () => _login(p),
                onDemo: _setDemo,
              ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _section,
        onDestinationSelected: (i) => setState(() => _section = i),
        height: 68,
        backgroundColor: c.card,
        surfaceTintColor: Colors.transparent,
        indicatorColor: c.accent.withValues(alpha: 0.16),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.speed_outlined),
            selectedIcon: const Icon(Icons.speed_rounded),
            label: l.tabNow,
          ),
          NavigationDestination(icon: const Icon(Icons.show_chart_rounded), label: l.tabHistory),
          NavigationDestination(
            icon: const Icon(Icons.calendar_view_week_outlined),
            selectedIcon: const Icon(Icons.calendar_view_week_rounded),
            label: l.tabPatterns,
          ),
        ],
      ),
    );
  }
}

class _ProviderPage extends StatelessWidget {
  const _ProviderPage({
    super.key,
    required this.section,
    required this.view,
    required this.now,
    required this.demo,
    required this.onRefresh,
    required this.onLogin,
    required this.onDemo,
  });

  final int section;
  final ProviderView view;
  final DateTime now;
  final bool demo;
  final Future<void> Function() onRefresh;
  final VoidCallback onLogin;
  final Future<void> Function(bool on) onDemo;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final locale = Localizations.localeOf(context).languageCode;
    final children = <Widget>[];

    if (demo) {
      children.add(_DemoBanner(onExit: () => onDemo(false)));
      children.add(const SizedBox(height: 12));
    }

    if (view.disabledNotice != null) {
      children.add(_Notice(text: view.disabledNotice!.isEmpty ? l.serviceDisabled : view.disabledNotice!));
      children.add(const SizedBox(height: 12));
    }

    if (!view.connected) {
      children.add(_ConnectCard(
        title: l.connectTitle(view.provider.displayName),
        body: view.provider == ProviderId.grok ? l.connectBodyGrok : l.connectBody,
        button: l.connectButton,
        onTap: onLogin,
        secondary: l.demoTry,
        onSecondary: () => onDemo(true),
      ));
    } else if (view.loggedOut) {
      children.add(_ConnectCard(
        title: l.loggedOutTitle,
        body: l.loggedOutBody(view.provider.displayName),
        button: l.relogin,
        onTap: onLogin,
        warning: true,
      ));
    } else if (section == 1 || section == 2) {
      children.add(_HistorySection(view: view, now: now, patterns: section == 2));
    } else {
      if (view.planLabel != null) {
        children.add(Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(20)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.workspace_premium_outlined, size: 16, color: c.text),
              const SizedBox(width: 6),
              Text(l.planBadge(view.planLabel!),
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.text)),
            ]),
          ),
        ));
        children.add(const SizedBox(height: 14));
      }
      if (view.windows.isEmpty) {
        children.add(Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(l.noDataYet, style: TextStyle(color: c.subtext)),
          ),
        ));
      } else {
        children.add(UsageCard(view: view, now: now));
      }
      if (view.lastSuccessAt != null) {
        children.add(const SizedBox(height: 12));
        children.add(Text(
          [
            l.lastRefreshed(fmtClock(view.lastSuccessAt!, locale)),
            if (view.stale) l.staleNote,
          ].join(' · '),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: c.subtext),
        ));
      }
    }

    return RefreshIndicator(
      onRefresh: view.connected && !view.loggedOut ? onRefresh : () async {},
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: children,
      ),
    );
  }
}

/// Patterns and History read the phone's stored readings; nothing is fetched.
class _HistorySection extends ConsumerWidget {
  const _HistorySection({required this.view, required this.now, required this.patterns});
  final ProviderView view;
  final DateTime now;
  final bool patterns;

  Duration _length(WindowKind kind, Duration fallback) {
    for (final wv in view.windows) {
      if (wv.window.kind == kind && wv.window.length > Duration.zero) return wv.window.length;
    }
    return fallback;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return ref.watch(historyProvider(view.provider)).when(
          // Keep showing the last result while a refresh reloads it.
          skipLoadingOnReload: true,
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) => EmptyNote(icon: Icons.error_outline_rounded, title: l.cannotLoad),
          data: (h) {
            if (patterns) {
              // Measured on the weekly limit; the 5-hour one resets too often.
              final weekly = h.weekly.isNotEmpty;
              return PatternsTab(
                points: weekly ? h.weekly : h.fiveHour,
                limitLabel: weekly ? l.weeklyLimit : l.fiveHourLimit,
              );
            }
            return HistoryTab(
              history: h,
              fiveHourLength: _length(WindowKind.fiveHour, const Duration(hours: 5)),
              weeklyLength: _length(WindowKind.weekly, const Duration(days: 7)),
              now: now,
            );
          },
        );
  }
}

class _ConnectCard extends StatelessWidget {
  const _ConnectCard({
    required this.title,
    required this.body,
    required this.button,
    required this.onTap,
    this.warning = false,
    this.secondary,
    this.onSecondary,
  });

  final String title, body, button;
  final VoidCallback onTap;
  final bool warning;
  final String? secondary;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(warning ? Icons.lock_clock_outlined : Icons.link_rounded,
                size: 32, color: warning ? c.warn : c.text),
            const SizedBox(height: 14),
            Text(title, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: c.text)),
            const SizedBox(height: 6),
            Text(body, style: TextStyle(fontSize: 15, color: c.subtext)),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: onTap,
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(button, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ),
            if (secondary != null) ...[
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: TextButton(
                  onPressed: onSecondary,
                  child: Text(secondary!, style: TextStyle(fontSize: 14, color: c.subtext)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Always on top while demo mode is on, so sample numbers are never mistaken
/// for real ones.
class _DemoBanner extends StatelessWidget {
  const _DemoBanner({required this.onExit});
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
      decoration: BoxDecoration(color: c.banner, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Icon(Icons.visibility_outlined, size: 18, color: c.bannerText),
          const SizedBox(width: 8),
          Expanded(child: Text(l.demoBanner, style: TextStyle(color: c.bannerText, fontSize: 14))),
          TextButton(
            onPressed: onExit,
            child: Text(l.demoExit, style: TextStyle(color: c.bannerText, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: c.banner, borderRadius: BorderRadius.circular(14)),
      child: Text(text, style: TextStyle(color: c.bannerText, fontSize: 14)),
    );
  }
}
