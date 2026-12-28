/// Services the app can read usage from.
enum ProviderId {
  claude,
  chatgpt,
  gemini,
  grok;

  String get displayName => switch (this) {
        ProviderId.claude => 'Claude',
        ProviderId.chatgpt => 'ChatGPT',
        ProviderId.gemini => 'Gemini',
        ProviderId.grok => 'Grok',
      };

  /// Host every request for this provider must go to (see remote config allowlist).
  String get host => switch (this) {
        ProviderId.claude => 'claude.ai',
        ProviderId.chatgpt => 'chatgpt.com',
        ProviderId.gemini => 'gemini.google.com',
        ProviderId.grok => 'grok.com',
      };

  /// Gemini and Grok (PRD §11.1, §11.2). Shown unless the user hides them in
  /// Settings; read only inside the service's
  /// own page while the app is open; login cookies are not copied out of the
  /// WebView.
  bool get experimental => this == ProviderId.gemini || this == ProviderId.grok;

  /// Hosts whose cookies and page storage are cleared on logout: the service
  /// itself and the sign-in hosts it sends the user through. Leaving the
  /// sign-in host behind keeps a half logged-in page that cannot sign in again.
  List<String> get cookieHosts => switch (this) {
        ProviderId.claude => const ['claude.ai'],
        ProviderId.chatgpt => const ['chatgpt.com', 'auth.openai.com', 'auth0.openai.com', 'openai.com'],
        ProviderId.gemini => const [
            'gemini.google.com', 'accounts.google.com', 'google.com',
            'accounts.youtube.com', 'youtube.com', 'accounts.google.co.kr', 'google.co.kr',
          ],
        ProviderId.grok => const ['grok.com', 'accounts.x.ai', 'auth.x.ai', 'x.ai'],
      };

  /// Tabs to show, in order.
  static List<ProviderId> visible({required bool experimental}) =>
      [for (final p in values) if (experimental || !p.experimental) p];

  static ProviderId? tryParse(String? value) {
    for (final p in ProviderId.values) {
      if (p.name == value) return p;
    }
    return null;
  }
}
