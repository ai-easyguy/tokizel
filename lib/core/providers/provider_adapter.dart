import '../net/transport.dart';
import '../remote_config/remote_config.dart';
import '../session/session_store.dart';
import '../usage/models.dart';
import '../util/json_path.dart';
import 'chatgpt_adapter.dart';
import 'claude_adapter.dart';
import 'gemini_adapter.dart';
import 'grok_adapter.dart';
import 'provider_id.dart';

/// Hosts that Google, Apple and Microsoft sign-in hop through. A signed-in
/// Google account bounces through accounts.youtube.com and the country domain
/// (accounts.google.co.kr, ...) to set cookies; sending any of those hops to the
/// outside browser breaks the flow (Google answers 400). Login WebView only.
bool isSignInHost(String host) {
  const suffixes = [
    'google.com',
    'accounts.youtube.com',
    'apple.com',
    'live.com',
    'microsoftonline.com',
    'microsoft.com',
  ];
  if (suffixes.any((s) => host == s || host.endsWith('.$s'))) return true;
  return RegExp(r'^accounts\.google\.[a-z]{2,3}(\.[a-z]{2})?$').hasMatch(host);
}

/// One service (TRD §4.1). Adapters only read usage and plan endpoints —
/// never conversations.
abstract class ProviderAdapter {
  ProviderId get id;

  /// Official login page opened in the in-app WebView.
  Uri get loginUrl;

  /// Hosts the login WebView may navigate to; anything else opens externally.
  List<String> get allowedHostSuffixes;

  /// JavaScript (async function body) run in the logged-in page. Returns 'ok'
  /// when the session can read usage — this is the login-complete check —
  /// and otherwise a short reason code (never account data) shown in the
  /// failure message so a screenshot tells us which step failed.
  String get loginCheckJs;

  /// Fetches usage. May update [session] (org id, plan, refreshed cookies);
  /// the caller saves it afterwards.
  Future<UsageSnapshot> fetchUsage(Transport transport, ProviderConfig config, SessionData session);

  static ProviderAdapter of(ProviderId id) => switch (id) {
        ProviderId.claude => ClaudeAdapter(),
        ProviderId.chatgpt => ChatGptAdapter(),
        ProviderId.gemini => GeminiAdapter(),
        ProviderId.grok => GrokAdapter(),
      };
}

/// Reads the plain windows described in the config.
List<UsageWindow> parseWindows(dynamic json, List<WindowSpec> specs, DateTime now) {
  final out = <UsageWindow>[];
  final seen = <String>{};
  for (final spec in specs) {
    final node = readPath(json, spec.path);
    if (node is! Map) continue;
    final pct = asDouble(readPath(node, spec.pct)) ??
        (spec.pctFallback == null ? null : asDouble(readPath(node, spec.pctFallback)));
    if (pct == null) continue;

    var resetsAt = asTime(readPath(node, spec.reset));
    if (resetsAt == null && spec.resetAfter != null) {
      final after = asDouble(readPath(node, spec.resetAfter));
      if (after != null) resetsAt = now.toUtc().add(Duration(seconds: after.round()));
    }

    var length = Duration(minutes: spec.lengthMin);
    if (spec.lengthSeconds != null) {
      final secs = asDouble(readPath(node, spec.lengthSeconds));
      if (secs != null && secs > 0) length = Duration(seconds: secs.round());
    }

    // Trust the real window length over the configured key (a plan may only
    // have a weekly window in the 'primary' slot).
    var key = spec.key;
    if (key == 'five_hour' && length >= const Duration(days: 2)) key = 'weekly';
    if (key == 'weekly' && length > Duration.zero && length < const Duration(days: 1)) key = 'five_hour';
    if (!seen.add(key)) continue;

    out.add(UsageWindow(
      key: key,
      kind: UsageWindow.kindForKey(key),
      usedPercent: pct,
      resetsAt: resetsAt,
      length: length,
    ));
  }
  return out;
}

/// Throws [FetchException] (endpointChanged) when nothing could be read.
void ensureParsed(List<UsageWindow> windows) {
  if (windows.isEmpty) {
    throw const FetchException(FetchError.endpointChanged, 'no usage windows in response');
  }
}
