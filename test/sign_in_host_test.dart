import 'package:ai_usage_monitor/core/providers/provider_adapter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Google, Apple and Microsoft sign-in hops stay in the login WebView', () {
    for (final h in [
      'accounts.google.com',
      'accounts.google.co.kr',
      'accounts.google.de',
      'accounts.youtube.com',
      'gds.google.com',
      'appleid.apple.com',
      'idmsa.apple.com',
      'login.live.com',
      'login.microsoftonline.com',
    ]) {
      expect(isSignInHost(h), isTrue, reason: h);
    }
  });

  test('other sites still open outside', () {
    for (final h in [
      'www.youtube.com',
      'evil-google.com',
      'google.com.evil.io',
      'accounts.google.evil.io',
      'example.com',
    ]) {
      expect(isSignInHost(h), isFalse, reason: h);
    }
  });
}
