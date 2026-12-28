import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import '../session/session_store.dart';
import '../usage/models.dart';
import 'page_fetch.dart';
import 'transport.dart';

/// What [WebViewTransport.capture] found on a page.
class CaptureResult {
  const CaptureResult({required this.host, required this.path, required this.chunks});

  /// Where the page ended up (a sign-in or check page means no usage).
  final String host;
  final String path;

  /// Page responses and inline scripts that contain the marker; nothing else.
  final List<String> chunks;
}

/// Runs `fetch()` in the active login page, or a hidden WebView for subsequent
/// foreground retries, using the service's own origin and cookies (TRD §4.4).
class WebViewTransport implements Transport {
  WebViewTransport({this.copyCookies = true}) : _controller = null;

  /// First usage fetch stays in the page that just completed sign-in.
  /// This transport borrows the controller; it never disposes that WebView.
  WebViewTransport.fromController(InAppWebViewController controller, {this.copyCookies = true})
      : _controller = controller;

  /// Copy the WebView's cookies back into the saved session after a request.
  /// Off for experimental services: their login stays in the WebView only.
  final bool copyCookies;

  final InAppWebViewController? _controller;
  InAppWebViewController? _ready;
  HeadlessInAppWebView? _headless;
  String? _host;

  /// Owned by one refresh; reuse its page for session and usage requests.
  Future<void> dispose() async {
    final page = _headless;
    _headless = null;
    _ready = null;
    _host = null;
    await page?.dispose();
  }

  @override
  Future<TransportResponse> get(Uri url, SessionData session, {Map<String, String>? headers}) =>
      send(url, session, headers: headers);

  Future<TransportResponse> post(Uri url, SessionData session,
          {required String body, Map<String, String>? headers}) =>
      send(url, session, method: 'POST', body: body, headers: headers);

  Future<TransportResponse> send(Uri url, SessionData session,
      {String method = 'GET', String? body, Map<String, String>? headers}) async {
    final active = _controller;
    if (active != null) return _fetch(active, url, session, method, body, headers);
    if (_host != null && _host != url.host) {
      throw const FetchException(FetchError.network, 'webview-origin-mismatch');
    }
    if (_ready != null) return _fetch(_ready!, url, session, method, body, headers);
    _host = url.host;
    final origin = Uri(scheme: 'https', host: url.host);
    await _restoreCookies(origin, session);

    final loaded = Completer<InAppWebViewController>();
    final headless = HeadlessInAppWebView(
      initialUrlRequest: URLRequest(url: WebUri('${origin.toString()}/')),
      initialSettings: _settings(session),
      onLoadStop: (controller, _) {
        if (!loaded.isCompleted) loaded.complete(controller);
      },
      onReceivedError: (controller, request, error) {
        if (request.isForMainFrame == true && !loaded.isCompleted) {
          loaded.completeError(const FetchException(FetchError.network, 'webview load'));
        }
      },
    );
    _headless = headless;
    try {
      await headless.run().timeout(const Duration(seconds: 30));
      final controller = await loaded.future.timeout(const Duration(seconds: 30));
      _ready = controller;
      return await _fetch(controller, url, session, method, body, headers);
    } on TimeoutException {
      throw const FetchException(FetchError.network, 'webview timeout');
    }
  }

  /// Opens [page] in a fresh hidden WebView and returns the page's own
  /// responses (and inline scripts) that contain [marker]. Used where the
  /// request format is not public (Gemini): the page asks, the app only
  /// keeps the marked answer. Waits up to [wait] for it to arrive.
  Future<CaptureResult> capture(Uri page, SessionData session,
      {required String marker, Duration wait = const Duration(seconds: 20)}) async {
    final loaded = Completer<InAppWebViewController>();
    final headless = HeadlessInAppWebView(
      initialUrlRequest: URLRequest(url: WebUri(page.toString())),
      initialUserScripts: UnmodifiableListView([
        UserScript(source: captureHookScript(marker), injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START),
      ]),
      initialSettings: _settings(session),
      onLoadStop: (controller, _) {
        if (!loaded.isCompleted) loaded.complete(controller);
      },
      onReceivedError: (controller, request, error) {
        if (request.isForMainFrame == true && !loaded.isCompleted) {
          loaded.completeError(const FetchException(FetchError.network, 'webview load'));
        }
      },
    );
    try {
      await headless.run().timeout(const Duration(seconds: 30));
      final controller = await loaded.future.timeout(const Duration(seconds: 30));
      final deadline = DateTime.now().add(wait);
      while (true) {
        final raw = await controller
            .evaluateJavascript(source: captureReadScript(marker))
            .timeout(const Duration(seconds: 10));
        if (raw is! String) throw const FetchException(FetchError.network, 'capture-no-result');
        final j = jsonDecode(raw) as Map<String, dynamic>;
        final result = CaptureResult(
          host: j['host'] as String? ?? '',
          path: j['path'] as String? ?? '',
          chunks: [for (final c in (j['chunks'] as List? ?? const [])) if (c is String) c],
        );
        // Done when the meter arrived, or the page went elsewhere (sign-in, check).
        if (result.chunks.isNotEmpty || result.host != page.host || DateTime.now().isAfter(deadline)) {
          return result;
        }
        await Future<void>.delayed(const Duration(milliseconds: 700));
      }
    } on TimeoutException {
      throw const FetchException(FetchError.network, 'webview timeout');
    } finally {
      await headless.dispose();
    }
  }

  static InAppWebViewSettings _settings(SessionData session) => InAppWebViewSettings(
        javaScriptEnabled: true,
        domStorageEnabled: true,
        allowFileAccess: false,
        allowContentAccess: false,
        geolocationEnabled: false,
        userAgent: session.userAgent.isEmpty ? null : session.userAgent,
      );

  Future<TransportResponse> _fetch(InAppWebViewController controller, Uri url, SessionData session,
      String method, String? body, Map<String, String>? headers) async {
    try {
      final result = await controller.callAsyncJavaScript(
        functionBody: pageFetchScript,
        arguments: {
          'url': url.toString(),
          'extra': headers ?? <String, String>{},
          'method': method,
          'body': ?body,
        },
      ).timeout(const Duration(seconds: 30));
      if (result == null || result.error != null || result.value == null) {
        // Do not surface arbitrary JavaScript errors containing page data.
        throw const FetchException(FetchError.network, 'page-fetch-failed');
      }
      final j = jsonDecode(result.value as String) as Map<String, dynamic>;
      if (copyCookies) {
        // fetch() handles Set-Cookie internally (including HttpOnly cookies).
        // Copy the refreshed jar back so background HTTP uses the new session.
        final cookies = await CookieManager.instance().getCookies(
          url: WebUri('https://${url.host}/'), webViewController: controller,
        ).timeout(const Duration(seconds: 10));
        session.cookies = [
          for (final c in cookies)
            if (c.name.isNotEmpty && c.value != null) StoredCookie(c.name, '${c.value}'),
        ];
      }
      return TransportResponse(
        status: (j['status'] as num).toInt(),
        body: j['body'] as String? ?? '',
        contentType: j['ct'] as String?,
        cfMitigated: j['cf'] == true,
      );
    } on TimeoutException {
      throw const FetchException(FetchError.network, 'webview timeout');
    }
  }

  /// Puts saved cookies back into the WebView jar if it lost them.
  static Future<void> _restoreCookies(Uri origin, SessionData session) async {
    if (session.cookies.isEmpty) return;
    final cm = CookieManager.instance();
    final existing = await cm.getCookies(url: WebUri(origin.toString()))
        .timeout(const Duration(seconds: 10));
    final names = existing.map((c) => c.name).toSet();
    for (final c in session.cookies) {
      if (names.contains(c.name)) continue;
      await cm.setCookie(
        url: WebUri(origin.toString()),
        name: c.name,
        value: c.value,
        isSecure: true,
      ).timeout(const Duration(seconds: 10));
    }
  }
}
