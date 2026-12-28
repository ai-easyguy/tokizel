import 'dart:convert';
import 'dart:io';

import 'package:ai_usage_monitor/core/providers/provider_id.dart';
import 'package:ai_usage_monitor/core/remote_config/remote_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final text = File('assets/default_config.json').readAsStringSync();

  test('bundled default parses', () {
    final c = RemoteConfig.tryParse(text);
    expect(c, isNotNull);
    expect(c!.of(ProviderId.claude).url('usage', {'orgId': 'abc'}).toString(),
        'https://claude.ai/api/organizations/abc/usage');
  });

  test('landing copy is identical to the bundled default', () {
    final landing = File('landing/config/v1.json').readAsStringSync();
    expect(jsonDecode(landing), jsonDecode(text));
  });

  Map<String, dynamic> mutable() => jsonDecode(text) as Map<String, dynamic>;

  test('rejects a URL on another host (cookies must never leak)', () {
    final j = mutable();
    j['providers']['claude']['urls']['usage'] = 'https://evil.example.com/{orgId}';
    expect(RemoteConfig.tryParse(jsonEncode(j)), isNull);
  });

  test('rejects lookalike hosts, http, ports and userinfo', () {
    for (final bad in [
      'https://claude.ai.evil.com/api',
      'https://evilclaude.ai/api',
      'http://claude.ai/api',
      'https://claude.ai:8443/api',
      'https://user@claude.ai/api',
      'https://chatgpt.com/api', // right shape, wrong provider
    ]) {
      final j = mutable();
      j['providers']['claude']['urls']['orgs'] = bad;
      expect(RemoteConfig.tryParse(jsonEncode(j)), isNull, reason: bad);
    }
  });

  test('rejects unknown schema and missing providers', () {
    final j = mutable()..['schema'] = 2;
    expect(RemoteConfig.tryParse(jsonEncode(j)), isNull);
    final k = mutable();
    (k['providers'] as Map).remove('chatgpt');
    expect(RemoteConfig.tryParse(jsonEncode(k)), isNull);
    expect(RemoteConfig.tryParse('not json'), isNull);
  });

  test('kill switch: enabled=false with notice', () {
    final j = mutable();
    j['providers']['chatgpt']['enabled'] = false;
    j['providers']['chatgpt']['notice'] = '점검 중';
    final c = RemoteConfig.tryParse(jsonEncode(j))!;
    expect(c.of(ProviderId.chatgpt).enabled, isFalse);
    expect(c.of(ProviderId.chatgpt).notice, '점검 중');
  });

  test('experimental services (F15/F16): optional, own host only, extra kept', () {
    final c = RemoteConfig.tryParse(text)!;
    expect(c.of(ProviderId.gemini).urlOr('usagePage', 'https://gemini.google.com/x').host, 'gemini.google.com');
    expect(c.of(ProviderId.grok).extra['models'], isA<List>());

    // An older config without them still parses; they get an enabled default.
    final j = mutable();
    (j['providers'] as Map)..remove('gemini')..remove('grok');
    final old = RemoteConfig.tryParse(jsonEncode(j))!;
    expect(old.of(ProviderId.grok).enabled, isTrue);
    expect(old.of(ProviderId.grok).urlOr('rateLimits', 'https://grok.com/rest/rate-limits').toString(),
        'https://grok.com/rest/rate-limits');

    // Their URLs are held to their own host like everyone else's.
    final k = mutable();
    k['providers']['grok']['urls']['rateLimits'] = 'https://evil.example.com/rest/rate-limits';
    expect(RemoteConfig.tryParse(jsonEncode(k)), isNull);
  });
}
