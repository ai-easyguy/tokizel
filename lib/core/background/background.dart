import 'dart:math';
import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import '../providers/provider_id.dart';
import '../usage/usage_repository.dart';

const _periodicName = 'usage-refresh';
const _periodicTask = 'refreshAll';

/// WorkManager entry point (TRD §10). Runs in its own isolate.
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, input) async {
    try {
      DartPluginRegistrant.ensureInitialized();
      final repo = await UsageRepository.create();
      try {
        await repo.refreshAll(foreground: false);
      } finally {
        await repo.db.close();
      }
      return true;
    } catch (_) {
      // Returning true keeps WorkManager from piling up retries; the next
      // 15-minute run tries again anyway.
      return true;
    }
  });
}

/// Widget ↻ button (home_widget interactivity). Runs in a background isolate.
@pragma('vm:entry-point')
Future<void> widgetBackgroundCallback(Uri? uri) async {
  WidgetsFlutterBinding.ensureInitialized();
  final target = uri?.queryParameters['provider'];
  final p = ProviderId.tryParse(target);
  // "all" comes from the usage notification's refresh button.
  if (p == null && target != 'all') return;
  final repo = await UsageRepository.create();
  try {
    // Throttled (10 s) like the in-app button; the widget is redrawn either way.
    if (p != null) {
      await repo.refresh(p);
    } else {
      await repo.refreshAll();
    }
    await repo.updateAllWidgets();
  } finally {
    await repo.db.close();
  }
}

class BackgroundScheduler {
  static Future<void> init() => Workmanager().initialize(callbackDispatcher);

  /// Every 15 minutes with network, small jitter. Doze may delay it.
  static Future<void> schedule() => Workmanager().registerPeriodicTask(
        _periodicName,
        _periodicTask,
        frequency: const Duration(minutes: 15),
        initialDelay: Duration(seconds: Random().nextInt(60)),
        constraints: Constraints(networkType: NetworkType.connected),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      );
}
