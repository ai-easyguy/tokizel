import 'package:ai_usage_monitor/core/providers/provider_id.dart';
import 'package:ai_usage_monitor/core/session/web_login_cleaner.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a cookie is expired as host-only and for every parent domain', () {
    expect(cookieDomainsFor('claude.ai'), [null, '.claude.ai']);
    expect(cookieDomainsFor('gemini.google.com'), [null, '.gemini.google.com', '.google.com']);
    expect(cookieDomainsFor('accounts.x.ai'), [null, '.accounts.x.ai', '.x.ai']);
  });

  test('logout also clears the sign-in hosts of each service', () {
    expect(ProviderId.chatgpt.cookieHosts, containsAll(['chatgpt.com', 'auth.openai.com']));
    expect(ProviderId.gemini.cookieHosts, containsAll(['gemini.google.com', 'accounts.google.com', 'google.com']));
    expect(ProviderId.grok.cookieHosts, containsAll(['grok.com', 'accounts.x.ai', 'x.ai']));
    for (final p in ProviderId.values) {
      expect(p.cookieHosts, contains(p.host));
    }
  });

  test('one service never lists another service host', () {
    for (final p in ProviderId.values) {
      for (final q in ProviderId.values) {
        if (p != q) expect(p.cookieHosts, isNot(contains(q.host)));
      }
    }
  });
}
