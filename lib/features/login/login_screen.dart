import 'dart:async';

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart' show DatabaseException;
import 'package:url_launcher/url_launcher.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/net/webview_transport.dart';
import '../../core/providers/provider_adapter.dart';
import '../../core/providers/provider_id.dart';
import '../../core/session/session_store.dart';
import '../../core/session/web_login_cleaner.dart';
import '../../core/usage/models.dart';
import '../../core/usage/usage_repository.dart';
import '../../l10n/app_localizations.dart';

/// PRD §4.3 / TRD §5.1: the service's official login page, untouched. The app
/// never reads form fields; it only checks whether the page is logged in.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, required this.provider});
  final ProviderId provider;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  late final ProviderAdapter _adapter = ProviderAdapter.of(widget.provider);
  InAppWebViewController? _web;
  static const _jsTimeout = Duration(seconds: 10);
  bool _busy = false; // a check (auto or manual) is running
  bool _checking = false; // manual check or completing an authenticated session
  bool _done = false;
  double _progress = 0;

  /// The page opens only after what an earlier login left behind is gone.
  bool _clean = false;

  /// Last answer of the quiet check, shown small so a screenshot tells the step.
  String? _step;

  /// A check that lands while the page is still redirecting gets no answer,
  /// and the last redirect may fire no further event. Keep asking quietly.
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _poll = Timer.periodic(const Duration(seconds: 2), (_) => _check());
    _startClean();
  }

  /// A login always starts from a clean page. Cookies or page data left by
  /// an earlier login or logout of this service (other services are not
  /// touched) can leave the site half signed in, where signing in again
  /// never finishes.
  Future<void> _startClean() async {
    final watch = Stopwatch()..start();
    var how = 'ok';
    try {
      // With no other service connected the whole WebView profile goes
      // (cookies, page storage, cache): the same state as a fresh install.
      final sessions = ref.read(repositoryProvider).sessions;
      var others = false;
      for (final p in ProviderId.values) {
        if (p != widget.provider && await sessions.has(p)) others = true;
      }
      if (!others) how = 'ok-all';
      // Long limit on purpose: a clean still running after the page opens
      // would delete the cookies of the new login.
      await clearWebLogin(
        widget.provider.cookieHosts,
        everything: !others,
      ).timeout(const Duration(seconds: 20));
    } catch (e) {
      how = e is TimeoutException ? 'timeout' : 'error';
    }
    _note('clean $how ${watch.elapsedMilliseconds}ms');
    if (mounted) setState(() => _clean = true);
  }

  void _setStep(String? step) {
    if (step != _step) _note('check ${step ?? '-'}');
    if (mounted && step != _step) setState(() => _step = step);
  }

  /// What the login page did, for the [진단 정보] sheet: hosts, the first
  /// path parts, status codes and check answers. No query strings, no form
  /// values, no account data.
  static const _build = 'v18';
  final _log = <String>[];
  final _opened = DateTime.now();

  void _note(String line) {
    if (_log.isNotEmpty && _log.last.endsWith(' $line')) return;
    final secs = DateTime.now().difference(_opened).inMilliseconds / 1000;
    _log.add('+${secs.toStringAsFixed(1)}s $line');
    if (_log.length > 120) _log.removeAt(0);
  }

  static String _place(Uri? u) {
    if (u == null) return '-';
    if (u.scheme != 'https' && u.scheme != 'http') return '${u.scheme}:';
    final parts = u.pathSegments
        .where((s) => s.isNotEmpty)
        .take(2)
        .map((s) => s.length > 24 || RegExp(r'\d{5,}').hasMatch(s) ? '~' : s);
    return '${u.host}/${parts.join('/')}';
  }

  void _showDiagnostics() {
    final l = AppLocalizations.of(context);
    final text = [
      'Tokizel $_build / ${widget.provider.name}',
      ..._log,
    ].join('\n');
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.loginDiag),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.loginDiagHint, style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 12),
              SelectableText(text, style: const TextStyle(fontSize: 11)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(MaterialLocalizations.of(ctx).closeButtonLabel),
          ),
          FilledButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: text));
              if (ctx.mounted) Navigator.of(ctx).pop();
              _toast(l.loginDiagCopied);
            },
            child: Text(l.loginDiagCopy),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  /// Failure message plus a short reason code, so a screenshot shows the step.
  void _fail(String code) {
    if (!mounted) return;
    _toast('${AppLocalizations.of(context).loginFailed} [$code]');
  }

  bool _allowedHost(String host) =>
      _adapter.allowedHostSuffixes.any(
        (s) => host == s || host.endsWith('.$s'),
      ) ||
      isSignInHost(host);

  /// After login x.ai walks a "cookie chain" through its sister sites
  /// (`https://<site>/set-cookie?...`). A hop sent to the outside browser
  /// finishes the login there instead of here.
  ///
  /// Popups are real second windows on every service: "Continue with Google"
  /// opens one and hands the result back to the page that opened it. Loaded
  /// over that page instead, the sign-in ends on a blank screen.
  late final bool _grok = widget.provider == ProviderId.grok;

  bool _cookieChainHop(Uri uri) =>
      _grok &&
      (uri.path.startsWith('/set-cookie') ||
          uri.path.startsWith('/cookie-chain'));
  static const _popupRoute = 'login-popup';

  /// Same rule for the page and any popup: allowed hosts stay, the rest opens
  /// outside the app.
  Future<NavigationActionPolicy> _navPolicy(NavigationAction action) async {
    final uri = action.request.url;
    if (uri == null || action.isForMainFrame != true) {
      return NavigationActionPolicy.ALLOW;
    }
    if (uri.scheme == 'about' || uri.scheme == 'data' || uri.scheme == 'blob') {
      return NavigationActionPolicy.ALLOW;
    }
    if (uri.scheme == 'https' &&
        (_allowedHost(uri.host) || _cookieChainHop(uri))) {
      return NavigationActionPolicy.ALLOW;
    }
    // Anything else (help pages, other sites, intent:// links) opens outside.
    _note('outside ${_place(uri)}');
    if (uri.scheme == 'https' || uri.scheme == 'http') {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
    return NavigationActionPolicy.CANCEL;
  }

  void _openPopup(int windowId) {
    if (!mounted) return;
    _note('popup');
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        settings: const RouteSettings(name: _popupRoute),
        builder: (ctx) => Scaffold(
          appBar: AppBar(
            title: Text(
              AppLocalizations.of(ctx).loginTitle(widget.provider.displayName),
            ),
          ),
          body: InAppWebView(
            windowId: windowId,
            initialSettings: InAppWebViewSettings(
              javaScriptEnabled: true,
              domStorageEnabled: true,
              thirdPartyCookiesEnabled: true,
              useShouldOverrideUrlLoading: true,
              allowFileAccess: false,
              allowContentAccess: false,
              geolocationEnabled: false,
              supportMultipleWindows: false,
              saveFormData: false,
            ),
            shouldOverrideUrlLoading: (_, action) => _navPolicy(action),
            onLoadStart: (_, url) => _note('p-start ${_place(url)}'),
            onLoadStop: (_, url) {
              _note('p-stop ${_place(url)}');
              _check();
            },
            onReceivedError: (_, request, error) {
              if (request.isForMainFrame == true) {
                _note('p-error ${error.type.name()} ${_place(request.url)}');
              }
            },
            onPermissionRequest: (_, request) async => PermissionResponse(
              resources: request.resources,
              action: PermissionResponseAction.DENY,
            ),
            onCloseWindow: (_) {
              _note('p-close');
              if (ctx.mounted) Navigator.of(ctx).maybePop();
              _check();
            },
          ),
        ),
      ),
    );
  }

  /// Runs on every page load; [manual] is the [로그인 확인] button.
  Future<void> _check({bool manual = false}) async {
    final web = _web;
    if (!mounted || web == null || _done) return;
    if (_busy) {
      if (manual) _toast(AppLocalizations.of(context).loginChecking);
      return;
    }
    _busy = true;
    if (manual) setState(() => _checking = true);
    try {
      // A page navigating mid-call can leave the JS bridge without an
      // answer; never let that block later checks.
      final url = await web.getUrl().timeout(_jsTimeout, onTimeout: () => null);
      if (!mounted) return;
      if (url == null || url.host != widget.provider.host) {
        // Still on a sign-in page (Google, X, …): not a failure yet.
        _setStep(url?.host);
        if (manual && url != null) {
          _toast(
            '${AppLocalizations.of(context).loginNotFinished} [${url.host}]',
          );
        } else if (manual) {
          _fail('no-url');
        }
        return;
      }
      final r = await web
          .callAsyncJavaScript(functionBody: _adapter.loginCheckJs)
          .timeout(_jsTimeout, onTimeout: () => null);
      final String code;
      if (r == null) {
        code = 'js-timeout';
      } else if (r.error != null) {
        code = 'js-error';
      } else {
        code = r.value is String ? r.value as String : 'js-${r.value}';
      }
      _setStep(code);
      if (code != 'ok') {
        if (manual) _fail(code);
        return;
      }
      if (!mounted) return;
      setState(() => _checking = true);
      await _saveAndFinish(web);
    } on TimeoutException {
      _fail('session-timeout');
    } on DatabaseException catch (e) {
      // Classify without displaying SQL statements, parameters or account data.
      final code = e.isDatabaseClosedError()
          ? 'db-closed'
          : e.isUniqueConstraintError()
          ? 'db-conflict'
          : e.isNoSuchTableError()
          ? 'db-schema'
          : 'db-${e.getResultCode() ?? 'unknown'}';
      _fail(code);
    } catch (e) {
      if (manual || _checking) _fail('check-${e.runtimeType}');
    } finally {
      _busy = false;
      if (mounted && _checking) setState(() => _checking = false);
    }
  }

  Future<void> _saveAndFinish(InAppWebViewController web) async {
    final origin = WebUri('https://${widget.provider.host}');
    final cookies = await CookieManager.instance()
        .getCookies(url: origin, webViewController: web)
        .timeout(_jsTimeout);
    final ua =
        await web
                .evaluateJavascript(source: 'navigator.userAgent')
                .timeout(_jsTimeout)
            as String? ??
        '';
    if (!mounted) return;
    // Experimental services keep their login in the WebView only (PRD §11.1):
    // the saved session is just a "connected" marker with no cookies.
    final keepInWebView = widget.provider.experimental;
    final session = SessionData(
      cookies: [
        if (!keepInWebView)
          for (final c in cookies)
            if (c.name.isNotEmpty && c.value != null)
              StoredCookie(c.name, '${c.value}'),
      ],
      userAgent: ua,
    );
    final outcome = await ref
        .read(repositoryProvider)
        .onLoggedIn(
          widget.provider,
          session,
          transport: WebViewTransport.fromController(
            web,
            copyCookies: !keepInWebView,
          ),
        );
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    final connected =
        outcome.status == RefreshStatus.ok ||
        outcome.status == RefreshStatus.disabled ||
        (outcome.status == RefreshStatus.failed &&
            outcome.error != FetchError.unauthorized);
    if (connected) {
      // Logged in. If the very first fetch hit a network/bot hiccup, data
      // arrives on the next refresh — still a successful connection.
      _done = true;
      _toast(l.loginDone);
      final nav = Navigator.of(context);
      nav.popUntil((r) => r.settings.name != _popupRoute);
      nav.pop(true);
    } else {
      await ref.read(repositoryProvider).sessions.delete(widget.provider);
      // The page says we are logged in but reading usage was refused: stop
      // the quiet re-checks so this message stays readable.
      _poll?.cancel();
      _setStep(
        'usage ${outcome.detail ?? outcome.error?.name ?? outcome.status.name}',
      );
      _fail(
        'usage ${outcome.detail ?? outcome.error?.name ?? outcome.status.name}',
      );
    }
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(msg), duration: const Duration(seconds: 3)),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final banner = switch (widget.provider) {
      ProviderId.claude => l.bannerClaude,
      ProviderId.chatgpt => l.bannerChatgpt,
      ProviderId.gemini => l.bannerGemini,
      ProviderId.grok => l.bannerGrok,
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(l.loginTitle(widget.provider.displayName)),
        actions: [
          IconButton(
            tooltip: l.loginDiag,
            icon: const Icon(Icons.bug_report_outlined),
            onPressed: _showDiagnostics,
          ),
          TextButton(
            onPressed: _checking ? null : () => _check(manual: true),
            child: Text(_checking ? l.loginChecking : l.loginCheck),
          ),
        ],
        bottom: _progress < 1
            ? PreferredSize(
                preferredSize: const Size.fromHeight(2),
                child: LinearProgressIndicator(value: _progress, minHeight: 2),
              )
            : null,
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: c.banner,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, size: 18, color: c.bannerText),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        banner,
                        style: TextStyle(fontSize: 13, color: c.bannerText),
                      ),
                      if (_step != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '${l.loginChecking} [$_step]',
                            style: TextStyle(
                              fontSize: 11,
                              color: c.bannerText.withValues(alpha: 0.75),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: !_clean
                ? const Center(child: CircularProgressIndicator())
                : InAppWebView(
                    initialUrlRequest: URLRequest(
                      url: WebUri(_adapter.loginUrl.toString()),
                    ),
                    initialSettings: InAppWebViewSettings(
                      javaScriptEnabled: true,
                      domStorageEnabled: true,
                      thirdPartyCookiesEnabled: true,
                      useShouldOverrideUrlLoading: true,
                      allowFileAccess: false,
                      allowContentAccess: false,
                      geolocationEnabled: false,
                      mediaPlaybackRequiresUserGesture: true,
                      supportMultipleWindows: true,
                      javaScriptCanOpenWindowsAutomatically: true,
                      saveFormData: false,
                    ),
                    onCreateWindow: (_, action) async {
                      _openPopup(action.windowId);
                      return true;
                    },
                    onWebViewCreated: (controller) {
                      _web = controller;
                      InAppWebViewController.getCurrentWebViewPackage()
                          .then((p) => _note('webview ${p?.versionName}'))
                          .catchError((_) {});
                    },
                    onProgressChanged: (_, p) =>
                        setState(() => _progress = p / 100),
                    onLoadStart: (_, url) => _note('start ${_place(url)}'),
                    onLoadStop: (_, url) {
                      _note('stop ${_place(url)}');
                      _check();
                    },
                    onReceivedError: (_, request, error) {
                      if (request.isForMainFrame == true) {
                        _note('error ${error.type.name()} ${_place(request.url)}');
                      }
                    },
                    onReceivedHttpError: (_, request, response) {
                      if (request.isForMainFrame == true) {
                        _note(
                          'http ${response.statusCode} ${_place(request.url)}',
                        );
                      }
                    },
                    onRenderProcessGone: (_, _) => _note('render-gone'),
                    onUpdateVisitedHistory: (_, _, _) => _check(),
                    onPermissionRequest: (_, request) async =>
                        PermissionResponse(
                          resources: request.resources,
                          action: PermissionResponseAction.DENY,
                        ),
                    shouldOverrideUrlLoading: (_, action) => _navPolicy(action),
                  ),
          ),
        ],
      ),
    );
  }
}
