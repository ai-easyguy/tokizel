import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'core/background/background.dart';
import 'core/notifications/notifier.dart';
import 'core/settings/app_settings.dart';
import 'core/usage/usage_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final repo = await UsageRepository.create();
  final settingsStore = SettingsStore(repo.prefs);

  // Background refresh, home-screen widgets and the usage notification are
  // Android features. On iPhone the app refreshes while it is open.
  if (Platform.isAndroid) {
    await BackgroundScheduler.init();
    if (settingsStore.load().onboardingDone) {
      await BackgroundScheduler.schedule();
    }
    await HomeWidget.registerInteractivityCallback(widgetBackgroundCallback);
  }

  // Put the usage notification back (after a restart or an app update).
  if (settingsStore.load().statusNotification) unawaited(repo.updateAllWidgets());

  final launchedFor = await AlertNotifier.instance.launchedFrom();
  if (launchedFor != null) AlertNotifier.tappedProvider.value = launchedFor;

  runApp(ProviderScope(
    overrides: [
      repositoryProvider.overrideWithValue(repo),
      settingsStoreProvider.overrideWithValue(settingsStore),
    ],
    child: const UsageApp(),
  ));
}
