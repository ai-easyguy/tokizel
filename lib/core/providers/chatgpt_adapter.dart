import '../net/transport.dart';
import '../remote_config/remote_config.dart';
import '../session/session_store.dart';
import '../usage/models.dart';
import '../util/json_path.dart';
import 'provider_adapter.dart';
import 'provider_id.dart';

/// chatgpt.com web session (TRD §4.3). The access token is fetched fresh on
/// every refresh and kept in memory only.
class ChatGptAdapter implements ProviderAdapter {
  @override
  ProviderId get id => ProviderId.chatgpt;

  @override
  Uri get loginUrl => Uri.parse('https://chatgpt.com/auth/login');

  @override
  List<String> get allowedHostSuffixes => const [
        'chatgpt.com',
        'openai.com',
        'accounts.google.com',
        'appleid.apple.com',
        'login.live.com',
        'login.microsoftonline.com',
        'challenges.cloudflare.com',
      ];

  @override
  String get loginCheckJs => '''
    if (location.hostname !== 'chatgpt.com') return 'other-host';
    const r = await fetch('/api/auth/session', {credentials: 'include', headers: {'Accept': 'application/json'}});
    if (!r.ok) return 'session-' + r.status;
    const j = await r.json();
    return j && j.accessToken ? 'ok' : 'no-token';
  ''';

  @override
  Future<UsageSnapshot> fetchUsage(Transport t, ProviderConfig config, SessionData s) async {
    final sessRes = await t.get(config.url('session'), s);
    s.applySetCookies(sessRes.setCookies);
    final sess = sessRes.jsonOrThrow();
    final token = sess is Map ? sess['accessToken'] : null;
    if (token is! String || token.isEmpty) {
      throw const FetchException(FetchError.unauthorized, 'no access token');
    }
    final usageRes = await t.get(config.url('usage'), s, headers: {'Authorization': 'Bearer $token'});
    s.applySetCookies(usageRes.setCookies);
    final snap = parseUsage(usageRes.jsonOrThrow(), config);
    s.planLabel = snap.planLabel;
    return snap;
  }

  static UsageSnapshot parseUsage(dynamic json, ProviderConfig config, {DateTime? now}) {
    final at = now ?? DateTime.now();
    final windows = parseWindows(json, config.windows, at);
    ensureParsed(windows);
    final plan = readPath(json, config.planPath ?? 'plan_type');
    return UsageSnapshot(
      provider: ProviderId.chatgpt,
      planLabel: plan is String ? planLabelFor(plan) : null,
      windows: windows,
      fetchedAt: at,
    );
  }

  /// `plus` → `ChatGPT Plus`.
  static String planLabelFor(String planType) {
    final p = planType.trim().toLowerCase();
    if (p.isEmpty) return 'ChatGPT';
    final pretty = p
        .split(RegExp(r'[_\s-]+'))
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1))
        .join(' ');
    return 'ChatGPT $pretty';
  }
}
