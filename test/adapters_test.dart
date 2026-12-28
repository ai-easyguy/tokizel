import 'dart:convert';
import 'dart:io';

import 'package:ai_usage_monitor/core/net/transport.dart';
import 'package:ai_usage_monitor/core/providers/chatgpt_adapter.dart';
import 'package:ai_usage_monitor/core/providers/claude_adapter.dart';
import 'package:ai_usage_monitor/core/providers/provider_id.dart';
import 'package:ai_usage_monitor/core/remote_config/remote_config.dart';
import 'package:ai_usage_monitor/core/session/session_store.dart';
import 'package:ai_usage_monitor/core/usage/models.dart';
import 'package:flutter_test/flutter_test.dart';

dynamic fixture(String name) => jsonDecode(File('test/fixtures/$name').readAsStringSync());

/// Fake transport answering by URL path.
class FakeTransport implements Transport {
  FakeTransport(this.routes);
  final Map<String, TransportResponse> routes;
  final calls = <String>[];

  @override
  Future<TransportResponse> get(Uri url, SessionData session, {Map<String, String>? headers}) async {
    calls.add(url.path);
    return routes[url.path] ?? const TransportResponse(status: 404, body: '{}');
  }
}

TransportResponse ok(dynamic json) =>
    TransportResponse(status: 200, body: jsonEncode(json), contentType: 'application/json');

void main() {
  late RemoteConfig config;
  setUpAll(() {
    config = RemoteConfig.tryParse(File('assets/default_config.json').readAsStringSync())!;
  });

  group('Claude', () {
    test('parses five_hour, seven_day and per-model limits', () {
      final now = DateTime.utc(2026, 12, 11, 14, 40);
      final snap = ClaudeAdapter.parseUsage(fixture('claude_usage.json'), config.of(ProviderId.claude), now: now);
      expect(snap.windows.map((w) => w.key), ['five_hour', 'weekly', 'weekly_model:Fable']);

      final five = snap.windows[0];
      expect(five.usedPercent, 6);
      expect(five.length, const Duration(hours: 5));
      expect(five.resetsAt, DateTime.parse('2026-12-11T18:29:59.891250Z'));

      final weekly = snap.windows[1];
      expect(weekly.usedPercent, 55.6); // utilization_precise preferred
      expect(weekly.kind, WindowKind.weekly);

      final model = snap.windows[2];
      expect(model.kind, WindowKind.weeklyModel);
      expect(model.modelName, 'Fable');
      expect(model.allowancePercent, 50);
      expect(model.usedPercent, 0);
    });

    test('picks the chat org and names the plan', () {
      final org = ClaudeAdapter.pickChatOrg(fixture('claude_organizations.json'))!;
      expect(org['uuid'], '00000000-0000-0000-0000-000000000001');
      expect(ClaudeAdapter.planLabelFor(org), 'Claude Max 5x');
      expect(ClaudeAdapter.planLabelFor({'rate_limit_tier': 'default_claude_max_20x', 'capabilities': ['chat']}),
          'Claude Max 20x');
      expect(ClaudeAdapter.planLabelFor({'rate_limit_tier': 'default_claude_pro', 'capabilities': ['chat']}),
          'Claude Pro');
      expect(ClaudeAdapter.planLabelFor({'rate_limit_tier': 'default_claude_ai', 'capabilities': ['chat']}),
          'Claude Free');
    });

    test('fetch flow: orgs once, then usage; caches org id', () async {
      final t = FakeTransport({
        '/api/organizations': ok(fixture('claude_organizations.json')),
        '/api/organizations/00000000-0000-0000-0000-000000000001/usage': ok(fixture('claude_usage.json')),
      });
      final s = SessionData(cookies: [const StoredCookie('sessionKey', 'x')], userAgent: 'ua');
      final snap = await ClaudeAdapter().fetchUsage(t, config.of(ProviderId.claude), s);
      expect(snap.planLabel, 'Claude Max 5x');
      expect(s.orgId, '00000000-0000-0000-0000-000000000001');
      await ClaudeAdapter().fetchUsage(t, config.of(ProviderId.claude), s);
      expect(t.calls.where((c) => c == '/api/organizations').length, 1);
    });

    test('401 is unauthorized, Cloudflare page is blockedByBot', () async {
      final s = SessionData(cookies: const [], userAgent: 'ua');
      Future<FetchError?> errorFor(TransportResponse r) async {
        try {
          await ClaudeAdapter().fetchUsage(FakeTransport({'/api/organizations': r}), config.of(ProviderId.claude), s);
          return null;
        } on FetchException catch (e) {
          return e.error;
        }
      }

      expect(await errorFor(const TransportResponse(status: 401, body: '{}')), FetchError.unauthorized);
      expect(
        await errorFor(const TransportResponse(
            status: 403, body: '<html>Just a moment...</html>', contentType: 'text/html')),
        FetchError.blockedByBot,
      );
      expect(await errorFor(const TransportResponse(status: 403, body: '{"error":"x"}', contentType: 'application/json')),
          FetchError.unauthorized);
      expect(await errorFor(const TransportResponse(status: 503, body: '')), FetchError.network);
    });

    test('unknown response shape is endpointChanged', () {
      expect(
        () => ClaudeAdapter.parseUsage({'something': 'else'}, config.of(ProviderId.claude)),
        throwsA(isA<FetchException>().having((e) => e.error, 'error', FetchError.endpointChanged)),
      );
    });
  });

  group('ChatGPT', () {
    test('parses primary/secondary windows with epoch reset_at', () {
      final snap = ChatGptAdapter.parseUsage(fixture('chatgpt_usage.json'), config.of(ProviderId.chatgpt));
      expect(snap.planLabel, 'ChatGPT Plus');
      expect(snap.windows.map((w) => w.key), ['five_hour', 'weekly']);
      expect(snap.windows[0].length, const Duration(hours: 5));
      expect(snap.windows[0].resetsAt, DateTime.fromMillisecondsSinceEpoch(1797012832000, isUtc: true));
      expect(snap.windows[1].usedPercent, 9);
      expect(snap.windows[1].length, const Duration(days: 7));
    });

    test('falls back to reset_after_seconds', () {
      final j = fixture('chatgpt_usage.json') as Map<String, dynamic>;
      (j['rate_limit']['primary_window'] as Map).remove('reset_at');
      final now = DateTime.utc(2026, 12, 11, 12);
      final snap = ChatGptAdapter.parseUsage(j, config.of(ProviderId.chatgpt), now: now);
      expect(snap.windows[0].resetsAt, now.add(const Duration(seconds: 13255)));
    });

    test('a weekly window in the primary slot is labelled weekly', () {
      final j = fixture('chatgpt_usage.json') as Map<String, dynamic>;
      (j['rate_limit'] as Map)['primary_window'] = {
        'used_percent': 12,
        'limit_window_seconds': 604800,
        'reset_at': 1797548438,
      };
      (j['rate_limit'] as Map)['secondary_window'] = null;
      final snap = ChatGptAdapter.parseUsage(j, config.of(ProviderId.chatgpt));
      expect(snap.windows.single.key, 'weekly');
    });

    test('fetch flow sends the bearer token; no token means logged out', () async {
      final s = SessionData(cookies: const [], userAgent: 'ua');
      final t = FakeTransport({
        '/api/auth/session': ok({'accessToken': 'tok'}),
        '/backend-api/wham/usage': ok(fixture('chatgpt_usage.json')),
      });
      final snap = await ChatGptAdapter().fetchUsage(t, config.of(ProviderId.chatgpt), s);
      expect(snap.windows, hasLength(2));

      final noToken = FakeTransport({'/api/auth/session': ok({})});
      expect(
        () => ChatGptAdapter().fetchUsage(noToken, config.of(ProviderId.chatgpt), s),
        throwsA(isA<FetchException>().having((e) => e.error, 'error', FetchError.unauthorized)),
      );
    });

    test('plan names', () {
      expect(ChatGptAdapter.planLabelFor('pro'), 'ChatGPT Pro');
      expect(ChatGptAdapter.planLabelFor('free'), 'ChatGPT Free');
      expect(ChatGptAdapter.planLabelFor('team_plus'), 'ChatGPT Team Plus');
    });
  });

  group('Session cookies', () {
    test('Set-Cookie updates, adds and deletes', () {
      final s = SessionData(cookies: [const StoredCookie('a', '1'), const StoredCookie('b', '2')], userAgent: 'ua');
      final changed = s.applySetCookies([
        'a=9; Path=/; Secure; HttpOnly',
        'c=3; Path=/',
        'b=; Max-Age=0; Path=/',
      ]);
      expect(changed, isTrue);
      expect(s.cookieHeader, 'a=9; c=3');
    });
  });
}
