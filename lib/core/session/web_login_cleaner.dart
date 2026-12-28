import 'package:flutter_inappwebview/flutter_inappwebview.dart';

/// Domain attributes a cookie readable at [host] may have been set with:
/// none (host-only), the host itself, and each parent down to two labels.
List<String?> cookieDomainsFor(String host) {
  final labels = host.split('.');
  return [
    null,
    for (var i = 0; i + 2 <= labels.length; i++) '.${labels.sublist(i).join('.')}',
  ];
}

/// Removes a service's login from the app's WebView (TRD §5.3).
///
/// The plugin's own `deleteCookies` expires cookies without the `Secure`
/// attribute, which the WebView refuses for `__Secure-` / `__Host-` cookies
/// (the session cookies of most services). That left a half logged-in page
/// that could not sign in again. Here every cookie is expired as a secure
/// cookie, for each domain it may belong to, and the page storage goes too.
///
/// With [everything] (no other service is connected) the whole WebView
/// profile is cleared, which also covers sign-in hosts not listed.
Future<void> clearWebLogin(List<String> hosts, {bool everything = false}) async {
  final cm = CookieManager.instance();
  await Future.wait([for (final host in hosts) _clearHost(cm, host)]);
  if (everything) {
    try {
      await cm.deleteAllCookies();
    } catch (_) {}
    try {
      await WebStorageManager.instance().deleteAllData();
    } catch (_) {}
    try {
      await InAppWebViewController.clearAllCache();
    } catch (_) {}
  }
}

Future<void> _clearHost(CookieManager cm, String host) async {
  final url = WebUri('https://$host');
  try {
    final cookies = await cm.getCookies(url: url);
    await Future.wait([
      for (final c in cookies)
        if (c.name.isNotEmpty)
          for (final domain in cookieDomainsFor(host))
            for (final path in {'/', if ((c.path ?? '').isNotEmpty) c.path!})
              cm.setCookie(
                url: url, name: c.name, value: 'x', path: path, domain: domain,
                maxAge: -1, expiresDate: 1000, isSecure: true,
              ),
    ]);
  } catch (_) {}
  try {
    await WebStorageManager.instance().deleteOrigin(origin: 'https://$host');
  } catch (_) {}
}
