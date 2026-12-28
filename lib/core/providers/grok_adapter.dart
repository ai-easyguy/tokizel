import 'dart:convert';

import '../net/transport.dart';
import '../net/webview_transport.dart';
import '../remote_config/remote_config.dart';
import '../session/session_store.dart';
import '../usage/models.dart';
import '../util/json_path.dart';
import 'provider_adapter.dart';
import 'provider_id.dart';

/// Grok remaining-message counts (PRD §11.2, experimental). Asked from inside
/// grok.com, because requests from outside the page stopped working in 2026.
/// The paid weekly pool needs a browser-held key and is not read yet.
class GrokAdapter implements ProviderAdapter {
  /// Used when the config names no models.
  static const defaultModels = [
    {'model': 'grok-4-auto', 'kind': 'DEFAULT'},
  ];

  @override
  ProviderId get id => ProviderId.grok;

  @override
  Uri get loginUrl => Uri.parse('https://accounts.x.ai/sign-in?redirect=grok-com');

  @override
  List<String> get allowedHostSuffixes => const [
        'grok.com',
        'grokipedia.com', // x.ai sister site in the post-login cookie chain
        'x.ai',
        'x.com',
        'twitter.com',
        'accounts.google.com',
        'appleid.apple.com',
        'challenges.cloudflare.com',
      ];

  @override
  String get loginCheckJs => '''
    if (location.hostname !== 'grok.com') return 'other-host';
    if (document.readyState !== 'complete') return 'loading';
    if (document.querySelector('a[href*="sign-in"], a[href*="accounts.x.ai"]')) return 'not-signed-in';
    const r = await fetch('/rest/rate-limits', {
      method: 'POST', credentials: 'include',
      headers: {'Content-Type': 'application/json'},
      body: JSON.stringify({requestKind: 'DEFAULT', modelName: 'grok-4-auto'})
    });
    if (r.status === 401 || r.status === 403) return 'session-' + r.status;
    return r.ok ? 'ok' : 'rate-' + r.status;
  ''';

  @override
  Future<UsageSnapshot> fetchUsage(Transport t, ProviderConfig config, SessionData s) async {
    if (t is! WebViewTransport) throw const FetchException(FetchError.network, 'needs-app-open');
    final at = DateTime.now();
    final url = config.urlOr('rateLimits', 'https://grok.com/rest/rate-limits');
    final models = (config.extra['models'] as List?)?.whereType<Map>().toList() ?? defaultModels;
    final windows = <UsageWindow>[];
    dynamic last;
    for (final m in models) {
      final model = m['model'] as String? ?? 'grok-4-auto';
      final res = await t.post(
        url,
        s,
        body: jsonEncode({'requestKind': m['kind'] as String? ?? 'DEFAULT', 'modelName': model}),
        headers: const {'Content-Type': 'application/json'},
      );
      last = res.jsonOrThrow();
      final w = parseRateLimit(last, model: model, label: m['label'] as String?,
          fallbackTotal: asDouble(m['total']), now: at);
      if (w != null && windows.every((x) => x.key != w.key)) windows.add(w);
    }
    if (windows.isEmpty) {
      // Field names only (never values), so a screenshot shows what changed.
      final keys = last is Map ? last.keys.take(8).join(',') : last.runtimeType.toString();
      throw FetchException(FetchError.endpointChanged, 'grok fields: $keys');
    }
    return UsageSnapshot(provider: ProviderId.grok, windows: windows, fetchedAt: at);
  }

  /// One model's limit. Uses the top level, or the high/low effort block when
  /// the count sits there. Null when no percentage can be worked out.
  static UsageWindow? parseRateLimit(dynamic json,
      {required String model, String? label, double? fallbackTotal, DateTime? now}) {
    if (json is! Map) return null;
    final at = now ?? DateTime.now();
    Map? node;
    for (final candidate in [json, json['highEffortRateLimits'], json['lowEffortRateLimits']]) {
      if (candidate is Map && candidate['remainingQueries'] != null) {
        node = candidate;
        break;
      }
    }
    if (node == null) return null;
    final remaining = asDouble(node['remainingQueries']);
    if (remaining == null) return null;
    final total = asDouble(node['totalQueries']) ?? asDouble(json['totalQueries']) ?? fallbackTotal;
    final double pct;
    if (total != null && total > 0) {
      pct = ((total - remaining) / total * 100).clamp(0, 100).toDouble();
    } else if (remaining <= 0) {
      pct = 100;
    } else {
      return null;
    }
    final window = asDouble(node['windowSizeSeconds']) ?? asDouble(json['windowSizeSeconds']);
    final wait = asDouble(node['waitTimeSeconds']) ?? asDouble(json['waitTimeSeconds']);
    final resetsAt = wait != null && wait > 0
        ? at.toUtc().add(Duration(seconds: wait.round()))
        : asTime(json['resetsAt'] ?? json['resetTime']);
    return UsageWindow(
      key: 'rolling:$model',
      kind: WindowKind.rolling,
      usedPercent: pct,
      resetsAt: resetsAt,
      length: window != null && window > 0 ? Duration(seconds: window.round()) : const Duration(hours: 2),
      modelName: label,
    );
  }
}
