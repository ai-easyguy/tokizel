import 'package:shared_preferences/shared_preferences.dart';

enum ThemePref { system, light, dark }

class AppSettings {
  const AppSettings({
    this.theme = ThemePref.system,
    this.onboardingDone = false,
    this.notifyThreshold = true,
    this.notifyPercent = defaultNotifyPercent,
    this.notifyReset = true,
    this.demoMode = false,
    this.experimental = true,
    this.statusNotification = false,
  });

  /// Choices offered for the usage alert (PRD §11.3, F17).
  static const notifyPercentChoices = [70, 80, 90, 95];
  static const defaultNotifyPercent = 90;

  final ThemePref theme;
  final bool onboardingDone;
  final bool notifyThreshold;

  /// Alert when a limit reaches this many percent.
  final int notifyPercent;
  final bool notifyReset;

  /// Sample numbers instead of real accounts (F18). Screens only: nothing is
  /// fetched, stored or sent while it is on.
  final bool demoMode;

  /// Show Gemini and Grok (F15, F16). On unless the user hides them.
  final bool experimental;

  /// Keep a notification with the current usage in the shade (F19).
  final bool statusNotification;

  AppSettings copyWith({
    ThemePref? theme,
    bool? onboardingDone,
    bool? notifyThreshold,
    int? notifyPercent,
    bool? notifyReset,
    bool? demoMode,
    bool? experimental,
    bool? statusNotification,
  }) =>
      AppSettings(
        theme: theme ?? this.theme,
        onboardingDone: onboardingDone ?? this.onboardingDone,
        notifyThreshold: notifyThreshold ?? this.notifyThreshold,
        notifyPercent: notifyPercent ?? this.notifyPercent,
        notifyReset: notifyReset ?? this.notifyReset,
        demoMode: demoMode ?? this.demoMode,
        experimental: experimental ?? this.experimental,
        statusNotification: statusNotification ?? this.statusNotification,
      );
}

/// Plain preferences (no secrets here — sessions live in SessionStore).
class SettingsStore {
  SettingsStore(this._prefs);
  final SharedPreferences _prefs;

  static const _kTheme = 'settings.theme';
  static const _kOnboarding = 'settings.onboardingDone';
  static const _kThreshold = 'settings.notifyThreshold';
  static const _kPercent = 'settings.notifyPercent';
  static const _kReset = 'settings.notifyReset';
  static const _kDemo = 'settings.demoMode';
  // Not the older 'settings.experimental': every save wrote its default (off),
  // which would keep the tabs hidden after an update.
  static const _kExperimental = 'settings.showGeminiGrok';
  static const _kStatus = 'settings.statusNotification';

  AppSettings load() {
    final pct = _prefs.getInt(_kPercent);
    return AppSettings(
      theme: ThemePref.values.firstWhere(
        (t) => t.name == _prefs.getString(_kTheme),
        orElse: () => ThemePref.system,
      ),
      onboardingDone: _prefs.getBool(_kOnboarding) ?? false,
      notifyThreshold: _prefs.getBool(_kThreshold) ?? true,
      notifyPercent: AppSettings.notifyPercentChoices.contains(pct) ? pct! : AppSettings.defaultNotifyPercent,
      notifyReset: _prefs.getBool(_kReset) ?? true,
      demoMode: _prefs.getBool(_kDemo) ?? false,
      experimental: _prefs.getBool(_kExperimental) ?? true,
      statusNotification: _prefs.getBool(_kStatus) ?? false,
    );
  }

  Future<void> save(AppSettings s) async {
    await _prefs.setString(_kTheme, s.theme.name);
    await _prefs.setBool(_kOnboarding, s.onboardingDone);
    await _prefs.setBool(_kThreshold, s.notifyThreshold);
    await _prefs.setInt(_kPercent, s.notifyPercent);
    await _prefs.setBool(_kReset, s.notifyReset);
    await _prefs.setBool(_kDemo, s.demoMode);
    await _prefs.setBool(_kExperimental, s.experimental);
    await _prefs.setBool(_kStatus, s.statusNotification);
  }
}
