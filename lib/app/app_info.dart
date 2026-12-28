/// App name (토키젤 / Tokizel) and links that are not decided yet (HANDOFF §2, TRD §17-5).
/// Change them here only — every screen, the widget and the config loader read these.
class AppInfo {
  AppInfo._();

  /// {앱이름} — shown in the app bar, onboarding and notifications.
  static const appName = '토키젤';
  static const appNameEn = 'Tokizel';

  /// {채널명} — "만든 사람 · {채널명}" in Settings. Empty string hides the line.
  static const channelName = '';

  /// YouTube channel link opened from Settings. Empty string hides the button.
  static const youtubeUrl = '';

  /// Landing domain hosting `config/v1.json` and `privacy.html`.
  /// Leave empty until the domain exists: the app then uses the bundled default config.
  static const landingDomain = '';

  static String? get configUrl =>
      landingDomain.isEmpty ? null : 'https://$landingDomain/config/v1.json';

  static String? get privacyUrl =>
      landingDomain.isEmpty ? null : 'https://$landingDomain/privacy.html';
}
