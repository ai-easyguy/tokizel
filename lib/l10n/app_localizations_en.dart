// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get tagline => 'Claude · ChatGPT · Gemini · Grok usage at a glance';

  @override
  String get promiseLocal => 'Your login stays on this phone';

  @override
  String get promiseNoServer =>
      'No developer server — conversations are never read';

  @override
  String get promiseFree => 'Free, no ads';

  @override
  String get disclaimerCheck =>
      'I understand this is not an official Anthropic, OpenAI, Google or xAI app and may stop working if the services change.';

  @override
  String get start => 'Get started';

  @override
  String connectTitle(String service) {
    return 'Connect $service';
  }

  @override
  String get connectBody =>
      'Just log in as usual to see your 5-hour and weekly usage.';

  @override
  String get connectBodyGrok =>
      'Just log in as usual to see how many questions you have left.';

  @override
  String get connectButton => 'Log in';

  @override
  String loginTitle(String service) {
    return '$service login';
  }

  @override
  String get loginCheck => 'Check login';

  @override
  String get loginDiag => 'Diagnostics';

  @override
  String get loginDiagHint =>
      'If login gets stuck, copy this and send it. It lists only the addresses and steps visited, never account details.';

  @override
  String get loginDiagCopy => 'Copy';

  @override
  String get loginDiagCopied => 'Copied';

  @override
  String get loginChecking => 'Checking login…';

  @override
  String get loginFailed => 'Couldn\'t confirm your login. Please try again.';

  @override
  String get loginNotFinished =>
      'Still signing in. Finish signing in, then tap this.';

  @override
  String get loginDone => 'Connected';

  @override
  String get bannerClaude =>
      'Signed up with Google? Enter the same Gmail address, tap \'Continue with email\' and log in with the code we email you.';

  @override
  String get bannerChatgpt =>
      'If Google sign-in is blocked, enter the same Gmail address and log in with the email code.';

  @override
  String get loggedOutTitle => 'You\'ve been logged out';

  @override
  String loggedOutBody(String service) {
    return 'Log in to $service again to keep seeing your usage.';
  }

  @override
  String get relogin => 'Log in again';

  @override
  String planBadge(String plan) {
    return '$plan subscriber';
  }

  @override
  String get fiveHourLimit => '5-hour limit';

  @override
  String get weeklyLimit => 'Weekly limit';

  @override
  String get otherLimit => 'Other limit';

  @override
  String modelLimitShare(String model, String pct) {
    return '$model · up to $pct% of weekly';
  }

  @override
  String modelLimit(String model) {
    return '$model · weekly';
  }

  @override
  String get levelOk => 'Plenty';

  @override
  String get levelMid => 'Moderate';

  @override
  String get levelWarn => 'Careful';

  @override
  String get levelDanger => 'Used up';

  @override
  String resetAt(String time) {
    return 'Resets $time';
  }

  @override
  String projected(String pct) {
    return 'Projected $pct%';
  }

  @override
  String get paceSlow => 'Slower than an even pace — plenty left';

  @override
  String get paceOnTrack => 'Right on pace';

  @override
  String get paceFast => 'Faster than an even pace';

  @override
  String paceRunOut(String time) {
    return 'Faster than an even pace — runs out around $time';
  }

  @override
  String exhausted(String time) {
    return 'Used up · available again at $time';
  }

  @override
  String get exhaustedNoTime => 'Used up';

  @override
  String lastRefreshed(String time) {
    return 'Last refreshed $time';
  }

  @override
  String get staleNote => 'Not updated';

  @override
  String get cannotLoad => 'Can\'t load right now';

  @override
  String get justUpdated => 'Just refreshed. Try again in 10 seconds.';

  @override
  String get serviceDisabled => 'This service is temporarily unavailable';

  @override
  String get noDataYet => 'No usage loaded yet. Pull down to refresh.';

  @override
  String get refresh => 'Refresh';

  @override
  String get settings => 'Settings';

  @override
  String get updateRequired =>
      'A new version is available. Please update from the store.';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get notifyThreshold => 'Usage alert';

  @override
  String notifyThresholdDesc(String pct) {
    return 'Alerts you when a limit reaches $pct%';
  }

  @override
  String get notifyReset => 'On reset';

  @override
  String get notifyResetDesc =>
      'Alert when a limit you used more than half of resets';

  @override
  String get notifyLogoutNote => 'You\'ll always be told when a login expires';

  @override
  String get statusNotif => 'Usage in the notification shade';

  @override
  String get statusNotifDesc =>
      'Keeps a notification showing the usage of your connected services. Turn it off to hide it.';

  @override
  String get widgetGuide => 'How to set up widgets';

  @override
  String get connectedServices => 'Accounts · Log out';

  @override
  String get statusConnected => 'Connected';

  @override
  String get statusNotConnected => 'Not connected';

  @override
  String get statusLoggedOut => 'Logged out';

  @override
  String get disconnect => 'Log out';

  @override
  String get connect => 'Connect';

  @override
  String disconnectConfirmTitle(String service) {
    return 'Log out of $service?';
  }

  @override
  String get disconnectConfirmBody =>
      'The login and usage history saved on this phone will be deleted.';

  @override
  String get cancel => 'Cancel';

  @override
  String get info => 'About';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get disclaimerTitle => 'Unofficial app notice';

  @override
  String get version => 'Version';

  @override
  String madeBy(String channel) {
    return 'Made by · $channel';
  }

  @override
  String get watchOnYoutube => 'Watch on YouTube';

  @override
  String get disclaimerBody =>
      'This app is not made or endorsed by Anthropic (Claude), OpenAI (ChatGPT), Google (Gemini) or xAI (Grok).\n\nIt reads the information each service\'s website uses internally, so it may stop working or show different numbers whenever the services change.\n\nNumbers are for reference; check each service for your exact limits.';

  @override
  String get privacyBody =>
      'Data collected: none. This app has no developer server and sends nothing to the developer or any third party.\n\nLogin: you log in on each service\'s official page shown inside the app (claude.ai, chatgpt.com, gemini.google.com and grok.com). The app never reads or stores your username or password.\n\nStored on the device: your login session (cookies) is encrypted with the Android Keystore, kept only on this phone and excluded from backups. Gemini and Grok sign-in state stays only in the in-app web view\'s private storage. Usage history is kept on this phone for 35 days, then deleted automatically.\n\nNetwork: only claude.ai, chatgpt.com, gemini.google.com and grok.com, only for the services you connect (usage and plan only — conversations are never read), plus a settings file used to follow address changes (contains no user data).\n\nNo ads, analytics or crash-reporting tools.\n\nDeletion: logging out of a service in Settings or uninstalling the app deletes everything it stored.';

  @override
  String get guideStep1Title => 'Add a widget';

  @override
  String get guideStep1Body =>
      'Long-press an empty spot on the home screen, open Widgets and add this app\'s Claude or ChatGPT widget.';

  @override
  String get guideStep2Title => 'Make a stack';

  @override
  String get guideStep2Body =>
      'Long-press the widget and tap \'Create stack\' (or \'Edit stack\').';

  @override
  String get guideStep3Title => 'Add the other service';

  @override
  String get guideStep3Body =>
      'Tap + to add the other service\'s widget, then swipe between them in one spot.';

  @override
  String get guideNote =>
      'Based on Samsung One UI 6 or later. On other phones, place the widgets side by side.';

  @override
  String get notifChannelName => 'Usage alerts';

  @override
  String get notifChannelDesc => 'Limit reached, limit reset, logged out';

  @override
  String notifThresholdTitle(String service, String limit, String pct) {
    return '$service $limit $pct% used';
  }

  @override
  String notifThresholdBody(String time) {
    return 'Resets $time';
  }

  @override
  String notifResetTitle(String service, String limit) {
    return '$service $limit has reset';
  }

  @override
  String notifLogoutTitle(String service) {
    return '$service login expired';
  }

  @override
  String get notifLogoutBody => 'Please log in again';

  @override
  String widgetNotConnected(String service) {
    return 'Connect $service in the app';
  }

  @override
  String get widgetFiveHour => '5-hour';

  @override
  String get widgetWeekly => 'Weekly';

  @override
  String widgetRunOut(String time) {
    return 'Runs out ~$time';
  }

  @override
  String get tabNow => 'Now';

  @override
  String get tabPatterns => 'Patterns';

  @override
  String get tabHistory => 'History';

  @override
  String durMinutes(String m) {
    return '${m}m';
  }

  @override
  String durHours(String h) {
    return '${h}h';
  }

  @override
  String durHoursMinutes(String h, String m) {
    return '${h}h ${m}m';
  }

  @override
  String durDays(String d) {
    return '${d}d';
  }

  @override
  String durDaysHours(String d, String h) {
    return '${d}d ${h}h';
  }

  @override
  String get patternsNeedMore => 'Shown once there is more history';

  @override
  String patternsNeedMoreBody(String days) {
    return 'Weekday and hour patterns appear after 3 days. This is day $days.';
  }

  @override
  String get patternsNoUse =>
      'There is history, but usage has not gone up yet.';

  @override
  String get patternsSummary => 'At a glance';

  @override
  String get patternsPeak => 'Busiest hours';

  @override
  String patternsPeakValue(String from, String to, String pct) {
    return '$from:00–$to:00 · $pct% of use';
  }

  @override
  String get patternsWeekend => 'Weekend vs weekdays';

  @override
  String patternsWeekendMore(String x) {
    return '$x× more per day on weekends';
  }

  @override
  String patternsWeekdayMore(String x) {
    return '$x× more per day on weekdays';
  }

  @override
  String get patternsWeekendSame => 'About the same';

  @override
  String get patternsWeekendOnly => 'Only on weekends';

  @override
  String get patternsWeekdayOnly => 'Only on weekdays';

  @override
  String get patternsBusiestDay => 'Busiest day';

  @override
  String patternsBusiestDayValue(String day, String v) {
    return '$day · $v% a day';
  }

  @override
  String get patternsHeatmap => 'Weekday × hour';

  @override
  String get patternsHeatmapHint =>
      'Darker means more use. Tap a cell for the value.';

  @override
  String patternsCell(String day, String hour, String v) {
    return '$day $hour:00 · $v%';
  }

  @override
  String get patternsDaily => 'Average per day';

  @override
  String patternsBasis(String limit, String days) {
    return 'Based on how much the $limit went up · last $days days';
  }

  @override
  String get range24h => '24h';

  @override
  String get range7d => '7d';

  @override
  String get range30d => '30d';

  @override
  String get historyTrend => 'Usage over time';

  @override
  String get historyNoData => 'No history in this period';

  @override
  String get historyAccuracy => 'How accurate the forecast was';

  @override
  String get historyAccuracyLead5h =>
      '5-hour limit · forecast 2 hours before reset';

  @override
  String get historyAccuracyLeadWeek =>
      'Weekly limit · forecast 1 day before reset';

  @override
  String historyAccuracyMean(String v, String n) {
    return 'Off by $v% on average · finished periods: $n';
  }

  @override
  String historyAccuracyRow(String p, String a) {
    return 'Forecast $p% → actual $a%';
  }

  @override
  String get historyAccuracyNone =>
      'Nothing to compare yet. Shown after a period ends.';

  @override
  String get historyCycles => 'Weekly periods';

  @override
  String get historyCyclesNone => 'No weekly history yet';

  @override
  String historyCyclePeak(String pct) {
    return 'Peak $pct%';
  }

  @override
  String historyCycleBlocked(String dur) {
    return 'Blocked for $dur';
  }

  @override
  String get historyCycleNotBlocked => 'Never blocked';

  @override
  String get historyOngoing => 'Ongoing';

  @override
  String get historyLocalNote =>
      'All history stays on this phone and is deleted after 35 days.';

  @override
  String rollingLimit(String hours) {
    return '$hours-hour limit';
  }

  @override
  String get bannerGemini =>
      'Sign in with your Google account. Your login is not copied into app storage.';

  @override
  String get bannerGrok =>
      'Sign in the way you usually do. Your login is not copied into app storage.';

  @override
  String get demoTry => 'Look around without logging in';

  @override
  String get demoBanner => 'Demo mode · sample numbers';

  @override
  String get demoExit => 'Turn off';

  @override
  String get demoMode => 'Demo mode';

  @override
  String get demoModeDesc => 'See every screen with sample numbers, no login';

  @override
  String get demoAccountsNote =>
      'Turn off demo mode to connect or log out of accounts';

  @override
  String get moreSection => 'Demo · more services';

  @override
  String get experimentalTitle => 'Show Gemini · Grok';

  @override
  String get experimentalDesc =>
      'Refreshes only while the app is open. No widget.';
}
