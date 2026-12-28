import 'dart:convert';
import 'dart:io' show Platform;

import 'package:home_widget/home_widget.dart';

import '../../l10n/app_localizations.dart';
import '../providers/provider_id.dart';
import '../usage/models.dart';
import '../usage/pace_calculator.dart';
import '../usage/usage_repository.dart';
import '../util/format.dart';

/// Writes display-only data for the native widgets (TRD §12). No session data
/// ever goes here.
class WidgetBridge {
  static const _androidPackage = 'com.aiusagemonitor.ai_usage_monitor';

  /// Null for services without a home screen widget (experimental ones).
  static String? _receiver(ProviderId p) => switch (p) {
        ProviderId.claude => '$_androidPackage.ClaudeWidgetProvider',
        ProviderId.chatgpt => '$_androidPackage.ChatGptWidgetProvider',
        ProviderId.gemini || ProviderId.grok => null,
      };

  static String colorName(UsageLevel level) => switch (level) {
        UsageLevel.ok => 'green',
        UsageLevel.mid => 'blue',
        UsageLevel.warn => 'orange',
        UsageLevel.danger => 'red',
      };

  static Map<String, Object?> buildData(
    ProviderView v,
    AppLocalizations l,
    String locale,
    DateTime now,
  ) {
    final base = <String, Object?>{'title': v.provider.displayName};
    if (!v.connected) {
      return {...base, 'connected': false, 'message': l.widgetNotConnected(v.provider.displayName)};
    }
    if (v.loggedOut) {
      return {...base, 'connected': false, 'message': l.loggedOutTitle};
    }
    final main = v.windows
        .where((w) => w.window.kind == WindowKind.fiveHour || w.window.kind == WindowKind.weekly);
    // A service without those two (Grok) shows the limits it does have.
    final rows = (main.isEmpty ? v.windows : main).take(2).map((wv) {
      final w = wv.window;
      String sub;
      if (wv.pace.status == PaceStatus.willRunOut) {
        sub = l.widgetRunOut(fmtResetTime(wv.pace.runOutAt!, now, locale));
      } else if (w.resetsAt != null) {
        sub = l.resetAt(fmtResetTime(w.resetsAt!, now, locale));
      } else {
        sub = '';
      }
      return {
        'label': shortWindowLabel(l, w),
        'pct': w.usedPercent.round().clamp(0, 100),
        'pctText': '${fmtPct(w.usedPercent)}%',
        'color': colorName(levelFor(w.usedPercent)),
        'sub': sub,
      };
    }).toList();
    return {
      ...base,
      'connected': true,
      'stale': v.stale,
      'updatedAt': v.lastSuccessAt == null ? '' : fmtClock(v.lastSuccessAt!, locale),
      'rows': rows,
      'message': rows.isEmpty ? l.noDataYet : null,
    };
  }

  static Future<void> update(ProviderView v, AppLocalizations l, String locale, DateTime now) async {
    if (Platform.isIOS) return; // no iPhone widget yet
    try {
      // Saved for every service: the usage notification lists them all.
      await HomeWidget.saveWidgetData<String>(v.provider.name, jsonEncode(buildData(v, l, locale, now)));
      final receiver = _receiver(v.provider);
      if (receiver != null) await HomeWidget.updateWidget(qualifiedAndroidName: receiver);
    } catch (_) {
      // No widget placed, or not running on Android (tests): nothing to update.
    }
  }

  /// Tells the native side whether to keep the usage notification up and for
  /// which services (in tab order). It redraws from the data saved above.
  static Future<void> syncStatus({required bool enabled, required List<ProviderId> providers}) async {
    if (Platform.isIOS) return; // Android-only notification
    try {
      await HomeWidget.saveWidgetData<bool>('status.enabled', enabled);
      await HomeWidget.saveWidgetData<String>('status.providers', providers.map((p) => p.name).join(','));
      await HomeWidget.updateWidget(qualifiedAndroidName: '$_androidPackage.StatusNotificationReceiver');
    } catch (_) {
      // Not running on Android (tests).
    }
  }
}
