import 'dart:convert';

import '../net/transport.dart';
import '../net/webview_transport.dart';
import '../remote_config/remote_config.dart';
import '../session/session_store.dart';
import '../usage/models.dart';
import '../util/json_path.dart';
import 'provider_adapter.dart';
import 'provider_id.dart';

/// Gemini app usage meter (PRD §11.1, experimental). The request format is not
/// public, so the app opens the usage page in a hidden WebView and keeps only
/// the page's own answer that carries the meter pools (`GXU_FIVE_HOURLY`,
/// `GXU_WEEKLY`). Login cookies never leave the WebView.
class GeminiAdapter implements ProviderAdapter {
  static const marker = 'GXU_';
  static const fiveHourPool = 'GXU_FIVE_HOURLY';
  static const weeklyPool = 'GXU_WEEKLY';

  @override
  ProviderId get id => ProviderId.gemini;

  @override
  // Gemini's signed-out page hides "Sign in" inside its side menu, so start
  // on Google's sign-in page and let it continue to Gemini.
  Uri get loginUrl => Uri.parse(
      'https://accounts.google.com/ServiceLogin?continue=https%3A%2F%2Fgemini.google.com%2Fapp');

  @override
  List<String> get allowedHostSuffixes => const ['gemini.google.com', 'accounts.google.com', 'gstatic.com'];

  /// Signed in when the page carries its per-user request token, or when it
  /// shows no sign-in link. Returns no account data.
  @override
  String get loginCheckJs => '''
    if (location.hostname !== 'gemini.google.com') return 'other-host';
    if (document.readyState !== 'complete') return 'loading';
    const d = window.WIZ_global_data;
    if (d && d.SNlM0e) return 'ok';
    if (document.querySelector('a[href*="accounts.google.com"]')) return 'not-signed-in';
    return location.pathname.indexOf('/app') === 0 ? 'ok' : 'not-signed-in';
  ''';

  @override
  Future<UsageSnapshot> fetchUsage(Transport t, ProviderConfig config, SessionData s) async {
    if (t is! WebViewTransport) throw const FetchException(FetchError.network, 'needs-app-open');
    final page = config.urlOr('usagePage', 'https://gemini.google.com/usage');
    final result = await t.capture(page, s, marker: marker);
    if (result.host.startsWith('accounts.google.')) {
      throw const FetchException(FetchError.unauthorized, 'google sign-in page');
    }
    if (result.path.startsWith('/sorry')) {
      throw const FetchException(FetchError.blockedByBot, 'google check page');
    }
    return parseUsage(result.chunks);
  }

  /// Reads the two pools out of whatever shape the page delivered: plain JSON,
  /// JSON behind an XSSI prefix, several JSON values in a row, or JSON packed
  /// inside JSON strings.
  static UsageSnapshot parseUsage(List<String> chunks, {DateTime? now}) {
    final at = now ?? DateTime.now();
    final found = <String, UsageWindow>{};
    for (final chunk in chunks) {
      for (final value in jsonValues(chunk, mustContain: marker)) {
        _walk(value, found, 0);
      }
    }
    final windows = [
      ?found['five_hour'],
      ?found['weekly'],
    ];
    if (windows.isEmpty) {
      throw FetchException(FetchError.endpointChanged, 'gemini pools not found (${chunks.length} chunks)');
    }
    return UsageSnapshot(provider: ProviderId.gemini, windows: windows, fetchedAt: at);
  }

  static void _walk(dynamic v, Map<String, UsageWindow> found, int depth) {
    if (depth > 40) return;
    if (v is Map) {
      final pool = _poolName(v);
      if (pool != null && v.containsKey('percentageUsed')) {
        final w = _window(pool, v);
        if (w != null) found.putIfAbsent(w.key, () => w);
      }
      for (final child in v.values) {
        _walk(child, found, depth + 1);
      }
    } else if (v is List) {
      for (final child in v) {
        _walk(child, found, depth + 1);
      }
    } else if (v is String && v.contains(marker)) {
      final t = v.trimLeft();
      if (t.startsWith('{') || t.startsWith('[') || t.startsWith(")]}'")) {
        for (final inner in jsonValues(v, mustContain: marker)) {
          _walk(inner, found, depth + 1);
        }
      }
    }
  }

  /// The pool this object describes, from any of its direct text values.
  static String? _poolName(Map v) {
    for (final value in v.values) {
      if (value is! String) continue;
      if (value.contains(fiveHourPool)) return fiveHourPool;
      if (value.contains(weeklyPool)) return weeklyPool;
    }
    return null;
  }

  static UsageWindow? _window(String pool, Map v) {
    final raw = asDouble(v['percentageUsed']);
    if (raw == null || raw.isNaN || raw < 0) return null;
    // Documented as a fraction (0.42 = 42 %); a value above 1 is taken as a percentage.
    final pct = raw <= 1 ? raw * 100 : raw;
    final reset = _time(_find(v, 'windowRefreshesAt', 0));
    final five = pool == fiveHourPool;
    return UsageWindow(
      key: five ? 'five_hour' : 'weekly',
      kind: five ? WindowKind.fiveHour : WindowKind.weekly,
      usedPercent: pct,
      resetsAt: reset,
      length: five ? const Duration(hours: 5) : const Duration(days: 7),
    );
  }

  static dynamic _find(dynamic v, String key, int depth) {
    if (depth > 6) return null;
    if (v is Map) {
      if (v.containsKey(key)) return v[key];
      for (final child in v.values) {
        final r = _find(child, key, depth + 1);
        if (r != null) return r;
      }
    } else if (v is List) {
      for (final child in v) {
        final r = _find(child, key, depth + 1);
        if (r != null) return r;
      }
    }
    return null;
  }

  /// ISO text, epoch seconds or milliseconds, or a {seconds, nanos} timestamp.
  static DateTime? _time(dynamic v) {
    if (v is Map) {
      final secs = asDouble(v['seconds']);
      if (secs == null) return null;
      return DateTime.fromMillisecondsSinceEpoch((secs * 1000).round(), isUtc: true);
    }
    return asTime(v);
  }
}

/// Every JSON value that can be cut out of [text], in order: the whole text if
/// it parses (after an XSSI prefix), otherwise each balanced {...} or [...]
/// block found in it. Unparsable pieces are skipped. With [mustContain], blocks
/// without that text are stepped over whole (keeps long scripts fast).
List<dynamic> jsonValues(String text, {String? mustContain}) {
  var s = text;
  final trimmed = s.trimLeft();
  if (trimmed.startsWith(")]}'")) s = trimmed.substring(4);
  try {
    return [jsonDecode(s)];
  } catch (_) {}
  final out = <dynamic>[];
  var i = 0;
  while (i < s.length) {
    final c = s.codeUnitAt(i);
    if (c != 0x7B && c != 0x5B) {
      i++;
      continue;
    }
    final end = _blockEnd(s, i);
    if (end < 0) {
      i++;
      continue;
    }
    final piece = s.substring(i, end + 1);
    if (mustContain != null && !piece.contains(mustContain)) {
      i = end + 1;
      continue;
    }
    try {
      out.add(jsonDecode(piece));
      i = end + 1;
    } catch (_) {
      i++;
    }
  }
  return out;
}

/// Index of the bracket closing the one at [start], respecting JSON strings.
int _blockEnd(String s, int start) {
  var depth = 0;
  var inString = false;
  for (var i = start; i < s.length; i++) {
    final c = s.codeUnitAt(i);
    if (inString) {
      if (c == 0x5C) {
        i++; // skip the escaped character
      } else if (c == 0x22) {
        inString = false;
      }
      continue;
    }
    if (c == 0x22) {
      inString = true;
    } else if (c == 0x7B || c == 0x5B) {
      depth++;
    } else if (c == 0x7D || c == 0x5D) {
      depth--;
      if (depth == 0) return i;
    }
  }
  return -1;
}
