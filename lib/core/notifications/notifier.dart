import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../l10n/app_localizations.dart';
import '../providers/provider_id.dart';
import '../usage/models.dart';
import '../util/format.dart';
import 'notify_rules.dart';

/// Local notifications only — no push service (TRD §11).
class AlertNotifier {
  AlertNotifier._();
  static final instance = AlertNotifier._();

  static const channelId = 'usage_alerts';

  /// Set when the user taps an alert; the home screen switches to that tab.
  static final tappedProvider = ValueNotifier<ProviderId?>(null);

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> init(AppLocalizations l) async {
    if (_ready) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_notification'),
        // iPhone: ask only when the user turns alerts on, not at launch.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (r) =>
          tappedProvider.value = ProviderId.tryParse(r.payload),
    );
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(AndroidNotificationChannel(
          channelId,
          l.notifChannelName,
          description: l.notifChannelDesc,
          importance: Importance.defaultImportance,
        ));
    _ready = true;
  }

  /// Provider whose alert launched the app, if any.
  Future<ProviderId?> launchedFrom() async {
    final d = await _plugin.getNotificationAppLaunchDetails();
    if (d?.didNotificationLaunchApp != true) return null;
    return ProviderId.tryParse(d!.notificationResponse?.payload);
  }

  Future<bool> requestPermission() async =>
      await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission() ??
      await _plugin
          .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, sound: true) ??
      false;

  Future<void> showEvent(
    AppLocalizations l,
    String locale,
    ProviderId p,
    NotifyEvent e,
    DateTime now,
  ) async {
    final w = e.window;
    final (String title, String? body) = switch (e.kind) {
      NotifyKind.threshold => (
          l.notifThresholdTitle(p.displayName, windowLabel(l, w!), '${e.percent ?? 90}'),
          w.resetsAt == null ? null : l.notifThresholdBody(fmtResetTime(w.resetsAt!, now, locale)),
        ),
      NotifyKind.reset => (l.notifResetTitle(p.displayName, windowLabel(l, w!)), null),
      NotifyKind.logout => (l.notifLogoutTitle(p.displayName), l.notifLogoutBody),
    };
    await _plugin.show(
      id: _id(p, e.kind, w),
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          l.notifChannelName,
          channelDescription: l.notifChannelDesc,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      payload: p.name,
    );
  }

  /// Stable id per provider/kind/window so a newer alert replaces an older one.
  static int _id(ProviderId p, NotifyKind k, UsageWindow? w) {
    var h = 0;
    for (final c in (w?.key ?? '*').codeUnits) {
      h = (h * 31 + c) & 0xFFFF;
    }
    return p.index * 1000000 + k.index * 100000 + h;
  }
}
