import '../net/transport.dart';
import '../remote_config/remote_config.dart';
import '../session/session_store.dart';
import '../usage/models.dart';
import '../util/json_path.dart';
import 'provider_adapter.dart';
import 'provider_id.dart';

/// claude.ai web session (TRD §4.2). Not the Claude Code OAuth client — that
/// one is off limits under the 2026-02 terms.
class ClaudeAdapter implements ProviderAdapter {
  static const _planRecheck = Duration(hours: 24);

  @override
  ProviderId get id => ProviderId.claude;

  @override
  Uri get loginUrl => Uri.parse('https://claude.ai/login');

  @override
  List<String> get allowedHostSuffixes => const [
        'claude.ai',
        'claude.com',
        'anthropic.com',
        'accounts.google.com',
        'appleid.apple.com',
        'challenges.cloudflare.com',
      ];

  @override
  String get loginCheckJs => '''
    if (location.pathname.startsWith('/login')) return 'login-page';
    const r = await fetch('/api/organizations', {credentials: 'include', headers: {'Accept': 'application/json'}});
    if (!r.ok) return 'orgs-' + r.status;
    const j = await r.json();
    if (!Array.isArray(j)) return 'orgs-shape';
    return j.some(o => (o.capabilities || []).includes('chat')) ? 'ok' : 'no-chat-org';
  ''';

  @override
  Future<UsageSnapshot> fetchUsage(Transport t, ProviderConfig config, SessionData s) async {
    final now = DateTime.now();
    final needOrgs = s.orgId == null ||
        s.planCheckedAt == null ||
        now.difference(s.planCheckedAt!) > _planRecheck;
    if (needOrgs) await _loadOrg(t, config, s);

    dynamic usage;
    try {
      usage = await _getUsage(t, config, s);
    } on FetchException catch (e) {
      // The cached org may be gone (plan change, org switch): look it up once more.
      if (needOrgs ||
          (e.error != FetchError.endpointChanged && e.error != FetchError.unauthorized)) {
        rethrow;
      }
      await _loadOrg(t, config, s);
      usage = await _getUsage(t, config, s);
    }
    return parseUsage(usage, config, planLabel: s.planLabel, now: now);
  }

  Future<dynamic> _getUsage(Transport t, ProviderConfig config, SessionData s) async {
    final res = await t.get(config.url('usage', {'orgId': s.orgId!}), s);
    s.applySetCookies(res.setCookies);
    return res.jsonOrThrow();
  }

  Future<void> _loadOrg(Transport t, ProviderConfig config, SessionData s) async {
    final res = await t.get(config.url('orgs'), s);
    s.applySetCookies(res.setCookies);
    final orgs = res.jsonOrThrow();
    final org = pickChatOrg(orgs);
    if (org == null) throw const FetchException(FetchError.unauthorized, 'no chat org');
    s.orgId = org['uuid'] as String;
    s.planLabel = planLabelFor(org, config.planPath);
    s.planCheckedAt = DateTime.now();
  }

  /// The org that can chat on claude.ai (API-only orgs are skipped).
  static Map<String, dynamic>? pickChatOrg(dynamic orgs) {
    if (orgs is! List) return null;
    for (final o in orgs) {
      if (o is Map && (o['capabilities'] as List? ?? const []).contains('chat') && o['uuid'] is String) {
        return Map<String, dynamic>.from(o);
      }
    }
    return null;
  }

  /// `default_claude_max_5x` → `Claude Max 5x`.
  static String planLabelFor(Map<String, dynamic> org, [String? planPath]) {
    final tier = (readPath(org, planPath ?? 'rate_limit_tier') as String? ?? '').toLowerCase();
    final caps = (org['capabilities'] as List? ?? const []).map((e) => '$e').toList();
    final mult = RegExp(r'(\d+)x').firstMatch(tier)?.group(1);
    if (tier.contains('max') || caps.contains('claude_max')) {
      return mult == null ? 'Claude Max' : 'Claude Max ${mult}x';
    }
    if (tier.contains('team') || caps.contains('claude_team')) return 'Claude Team';
    if (tier.contains('enterprise') || caps.contains('claude_enterprise')) return 'Claude Enterprise';
    if (tier.contains('pro') || caps.contains('claude_pro')) return 'Claude Pro';
    return 'Claude Free';
  }

  static UsageSnapshot parseUsage(dynamic json, ProviderConfig config,
      {String? planLabel, DateTime? now}) {
    final at = now ?? DateTime.now();
    final windows = parseWindows(json, config.windows, at);
    ensureParsed(windows);
    final mw = config.modelWindows;
    if (mw != null) windows.addAll(parseModelWindows(json, mw));
    return UsageSnapshot(
      provider: ProviderId.claude,
      planLabel: planLabel,
      windows: windows,
      fetchedAt: at,
    );
  }

  static List<UsageWindow> parseModelWindows(dynamic json, ModelWindowSpec spec) {
    final limits = readPath(json, spec.path);
    if (limits is! List) return const [];
    final shares = spec.sharesPath == null ? null : readPath(json, spec.sharesPath);
    final out = <UsageWindow>[];
    for (var i = 0; i < limits.length; i++) {
      final l = limits[i];
      if (l is! Map || readPath(l, spec.kindField) != spec.kindValue) continue;
      final name = readPath(l, spec.name);
      final pct = asDouble(readPath(l, spec.pct)) ??
          (spec.pctFallback == null ? null : asDouble(readPath(l, spec.pctFallback)));
      if (name is! String || name.isEmpty || pct == null) continue;
      double? allowance;
      if (shares is List && spec.shareIndexField != null && spec.allowanceField != null) {
        for (final s in shares) {
          if (s is Map && asDouble(s[spec.shareIndexField]) == i.toDouble()) {
            allowance = asDouble(readPath(s, spec.allowanceField));
          }
        }
      }
      out.add(UsageWindow(
        key: 'weekly_model:$name',
        kind: WindowKind.weeklyModel,
        usedPercent: pct,
        resetsAt: asTime(readPath(l, spec.reset)),
        length: Duration(minutes: spec.lengthMin),
        modelName: name,
        allowancePercent: allowance,
      ));
    }
    return out;
  }
}
