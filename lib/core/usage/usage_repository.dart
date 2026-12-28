import 'dart:ui' show PlatformDispatcher, Locale;

import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/app_localizations.dart';
import '../db/usage_db.dart';
import '../net/transport.dart';
import '../net/webview_transport.dart';
import '../notifications/notifier.dart';
import '../notifications/notify_rules.dart';
import '../providers/provider_adapter.dart';
import '../providers/provider_id.dart';
import '../remote_config/remote_config.dart';
import '../session/session_store.dart';
import '../session/web_login_cleaner.dart';
import '../settings/app_settings.dart';
import '../widget_bridge/widget_bridge.dart';
import 'models.dart';
import 'pace_calculator.dart';
import 'usage_analytics.dart';

class WindowView {
  const WindowView(this.window, this.pace);
  final UsageWindow window;
  final Pace pace;
}

/// Everything a screen or widget needs for one service.
class ProviderView {
  const ProviderView({
    required this.provider,
    required this.connected,
    this.loggedOut = false,
    this.planLabel,
    this.windows = const [],
    this.lastSuccessAt,
    this.stale = false,
    this.disabledNotice,
  });

  final ProviderId provider;
  final bool connected;
  final bool loggedOut;
  final String? planLabel;
  final List<WindowView> windows;
  final DateTime? lastSuccessAt;

  /// Last good data is older than an hour (PRD §4.4 데이터 오래됨).
  final bool stale;

  /// Set when the remote config switched this service off.
  final String? disabledNotice;
}

/// [skipped]: an experimental service asked to refresh in the background,
/// which it cannot (it is read inside a page while the app is open).
enum RefreshStatus { ok, throttled, notConnected, loggedOut, failed, disabled, skipped }

class RefreshOutcome {
  const RefreshOutcome(this.status, [this.error, this.detail]);
  final RefreshStatus status;
  final FetchError? error;

  /// Short technical reason ("HTTP 403", "webview timeout"); no account data.
  final String? detail;
}

/// Refresh pipeline (TRD §10): fetch → save → pace → alerts → widget.
class UsageRepository {
  UsageRepository({
    required this.db,
    required this.sessions,
    required this.config,
    required this.prefs,
    Transport? http,
    this.webLoginCleaner = clearWebLogin,
  }) : http = http ?? HttpTransport();

  final UsageDb db;
  final SessionStore sessions;
  final RemoteConfigService config;
  final SharedPreferences prefs;
  final Transport http;

  /// Clears a service's login from the WebView; replaced in tests.
  final Future<void> Function(List<String> hosts, {bool everything}) webLoginCleaner;

  static const throttle = Duration(seconds: 10);
  static const staleAfter = Duration(hours: 1);

  static Future<UsageRepository> create() async {
    final prefs = await SharedPreferences.getInstance();
    final l = localizations();
    await initializeDateFormatting(localeName());
    await AlertNotifier.instance.init(l);
    return UsageRepository(
      db: await UsageDb.open(),
      sessions: SessionStore(),
      config: RemoteConfigService(prefs),
      prefs: prefs,
    );
  }

  /// Device language, limited to what the app ships (ko, en).
  static String localeName() =>
      PlatformDispatcher.instance.locale.languageCode == 'ko' ? 'ko' : 'en';

  static AppLocalizations localizations() => lookupAppLocalizations(Locale(localeName()));

  Future<ProviderView> view(ProviderId p, {DateTime? now}) async {
    final at = now ?? DateTime.now();
    final cfg = await config.get();
    final pc = cfg.of(p);
    final connected = await sessions.has(p);
    final disabled = pc.enabled ? null : (pc.notice ?? cfg.notice ?? '');
    if (!connected) {
      return ProviderView(provider: p, connected: false, disabledNotice: disabled);
    }
    final meta = await db.getMeta(p);
    final snap = await db.latest(p);
    final windows = <WindowView>[];
    if (snap != null) {
      for (final w in snap.windows) {
        final since = w.resetsAt == null ? at.subtract(w.length) : w.resetsAt!.subtract(w.length);
        final history = await db.samples(p, w.key, since);
        windows.add(WindowView(w, computePace(w, at, history)));
      }
    }
    final last = meta.lastSuccessAt;
    return ProviderView(
      provider: p,
      connected: true,
      loggedOut: meta.loggedOut,
      planLabel: meta.planLabel ?? snap?.planLabel,
      windows: windows,
      lastSuccessAt: last,
      stale: last != null && at.difference(last) > staleAfter,
      disabledNotice: disabled,
    );
  }

  /// Stored readings of one limit since [since], oldest first (PRD §10).
  Future<List<HistoryPoint>> history(ProviderId p, String windowKey, DateTime since) =>
      db.history(p, windowKey, since);

  Future<List<ProviderId>> connectedProviders() async => [
        for (final p in ProviderId.values)
          if (await sessions.has(p)) p,
      ];

  Future<void> refreshAll({bool foreground = false}) async {
    for (final p in await connectedProviders()) {
      // Experimental services are read inside a page, so only while the app is open.
      if (p.experimental && !foreground) continue;
      await refresh(p, foreground: foreground);
    }
    await db.prune(DateTime.now());
  }

  /// [foreground] allows the WebView fallback. [ignoreThrottle] is for the
  /// first fetch right after login. [loginTransport] borrows the authenticated
  /// login page for that first fetch instead of starting a second WebView.
  Future<RefreshOutcome> refresh(
    ProviderId p, {
    bool foreground = false,
    bool ignoreThrottle = false,
    Transport? loginTransport,
  }) async {
    final now = DateTime.now();
    final session = await sessions.read(p);
    if (session == null) return const RefreshOutcome(RefreshStatus.notConnected);
    if (p.experimental && !foreground) return const RefreshOutcome(RefreshStatus.skipped);

    final meta = await db.getMeta(p);
    if (!ignoreThrottle && meta.lastAttemptAt != null && now.difference(meta.lastAttemptAt!) < throttle) {
      return const RefreshOutcome(RefreshStatus.throttled);
    }
    await db.markAttempt(p, now);

    var cfg = await config.get();
    if (!cfg.of(p).enabled) return const RefreshOutcome(RefreshStatus.disabled);

    final adapter = ProviderAdapter.of(p);
    // Experimental services are only read inside their own page, and their
    // login cookies stay in the WebView (never copied to app storage).
    final ownPage = p.experimental && loginTransport == null ? WebViewTransport(copyCookies: false) : null;
    final primary = loginTransport ?? ownPage ?? http;
    final previous = await db.latest(p);
    UsageSnapshot? snap;
    FetchError? error;
    String? detail;

    Future<UsageSnapshot> attempt(Transport t) => adapter.fetchUsage(t, cfg.of(p), session);

    try {
      try {
        snap = await attempt(primary);
      } on FetchException catch (e) {
        if (e.error == FetchError.endpointChanged) {
          // Maybe the service moved: pull the newest config and try once more.
          cfg = await config.get(force: true);
          if (!cfg.of(p).enabled) return const RefreshOutcome(RefreshStatus.disabled);
          snap = await attempt(primary);
        } else if ((e.error == FetchError.blockedByBot || e.error == FetchError.unauthorized) &&
            foreground && loginTransport == null && ownPage == null) {
          // Plain HTTP was refused. Before believing the session is dead, ask
          // from inside a real page, which carries every cookie the site set.
          detail = 'http ${e.detail ?? e.error.name}';
          final fallback = WebViewTransport();
          try {
            snap = await attempt(fallback);
          } finally {
            await fallback.dispose();
          }
        } else {
          rethrow;
        }
      }
    } on FetchException catch (e) {
      error = e.error;
      detail = [?detail, e.detail ?? e.error.name].join(' > ');
    } catch (e) {
      error = FetchError.unknown;
      detail = [?detail, e.runtimeType.toString()].join(' > ');
    } finally {
      await ownPage?.dispose();
    }

    // Cookies may have been refreshed even on failure.
    if (await sessions.has(p)) await sessions.write(p, session);

    final l = localizations();
    final locale = localeName();
    final settings = SettingsStore(prefs).load();

    if (snap != null) {
      await db.insertSnapshot(snap);
      await db.markSuccess(p, snap.fetchedAt, snap.planLabel ?? session.planLabel);
      final events = evaluateNotifications(
        previous: previous?.windows ?? const [],
        current: snap.windows,
        thresholdEnabled: settings.notifyThreshold,
        thresholdPercent: settings.notifyPercent,
        resetEnabled: settings.notifyReset,
      );
      for (final e in events) {
        if (await db.tryLogNotification(p, e.window!.key, e.logKind, e.cycleKey)) {
          await AlertNotifier.instance.showEvent(l, locale, p, e, now);
        }
      }
      await _updateWidget(p, l, locale);
      return const RefreshOutcome(RefreshStatus.ok);
    }

    if (error == FetchError.unauthorized) {
      final fails = await db.markAuthFailure(p);
      if (fails >= 2) {
        if (await db.tryLogNotification(p, '*', NotifyKind.logout.name, 0)) {
          await AlertNotifier.instance.showEvent(l, locale, p, const NotifyEvent(NotifyKind.logout, null, 0), now);
        }
        await _updateWidget(p, l, locale);
        return RefreshOutcome(RefreshStatus.loggedOut, FetchError.unauthorized, detail);
      }
    } else {
      await db.markError(p, error?.name ?? 'unknown');
    }
    await _updateWidget(p, l, locale);
    return RefreshOutcome(RefreshStatus.failed, error, detail);
  }

  Future<void> _updateWidget(ProviderId p, AppLocalizations l, String locale, {bool sync = true}) async {
    final now = DateTime.now();
    await WidgetBridge.update(await view(p, now: now), l, locale, now);
    if (sync) await syncStatusNotification();
  }

  Future<void> updateAllWidgets() async {
    final l = localizations();
    for (final p in ProviderId.values) {
      await _updateWidget(p, l, localeName(), sync: false);
    }
    await syncStatusNotification();
  }

  /// Shows, redraws or removes the usage notification (PRD F19) to match the
  /// setting. Uses the display data the widgets already get.
  Future<void> syncStatusNotification() async {
    try {
      // Another isolate (widget button, background run) may hold older values.
      await prefs.reload();
    } catch (_) {}
    final s = SettingsStore(prefs).load();
    await WidgetBridge.syncStatus(
      enabled: s.statusNotification,
      providers: ProviderId.visible(experimental: s.experimental),
    );
  }

  /// Called by the login screen once the official page reports a session.
  Future<RefreshOutcome> onLoggedIn(ProviderId p, SessionData s, {Transport? transport}) async {
    await sessions.write(p, s);
    await db.resetAuth(p);
    var outcome = await refresh(p, foreground: true, ignoreThrottle: true, loginTransport: transport);
    // Right after sign-in the page can still be settling (redirects, cookie
    // chain) and drop the first request. Ask once more before giving up.
    if (outcome.status == RefreshStatus.failed && outcome.error != FetchError.unauthorized) {
      await Future<void>.delayed(const Duration(seconds: 2));
      outcome = await refresh(p, foreground: true, ignoreThrottle: true, loginTransport: transport);
    }
    return outcome;
  }

  /// TRD §5.3: secure storage, WebView cookies, history, widget.
  Future<void> disconnect(ProviderId p) async {
    await sessions.delete(p);
    // With nothing else connected the whole WebView profile can go, which
    // also covers sign-in hosts that are not listed.
    var othersConnected = false;
    for (final other in ProviderId.values) {
      if (other != p && await sessions.has(other)) othersConnected = true;
    }
    try {
      await webLoginCleaner(p.cookieHosts, everything: !othersConnected);
    } catch (_) {}
    await db.deleteProvider(p);
    await _updateWidget(p, localizations(), localeName());
  }
}
