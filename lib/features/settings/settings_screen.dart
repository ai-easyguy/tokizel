import 'dart:io' show Platform;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/app_info.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/notifications/notifier.dart';
import '../../core/providers/provider_id.dart';
import '../../core/settings/app_settings.dart';
import '../home/home_controller.dart';
import '../login/login_screen.dart';
import '../../l10n/app_localizations.dart';
import 'info_screen.dart';
import 'widget_guide_screen.dart';

/// PRD §4.5.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final s = ref.watch(settingsProvider);
    final views = ref.watch(homeProvider).value ?? {};
    final settings = ref.read(settingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(l.settings)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // First, so logging out is visible without scrolling.
          _Section(l.connectedServices),
          // Demo mode shows sample accounts; real ones cannot change meanwhile.
          if (s.demoMode)
            _Group(children: [
              ListTile(
                leading: const Icon(Icons.visibility_outlined),
                title: Text(l.demoMode),
                subtitle: Text(l.demoAccountsNote),
              ),
            ])
          else
          _Group(children: [
            for (final p in ProviderId.visible(experimental: s.experimental))
              Builder(builder: (context) {
                final v = views[p];
                final connected = v?.connected ?? false;
                final status = !connected
                    ? l.statusNotConnected
                    : (v!.loggedOut ? l.statusLoggedOut : (v.planLabel ?? l.statusConnected));
                return ListTile(
                  title: Text(p.displayName, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(status),
                  trailing: connected
                      ? OutlinedButton.icon(
                          onPressed: () => _confirmDisconnect(context, ref, p),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: c.danger,
                            side: BorderSide(color: c.danger),
                          ),
                          icon: const Icon(Icons.logout_rounded, size: 18),
                          label: Text(l.disconnect),
                        )
                      : TextButton(
                          onPressed: () async {
                            final ok = await Navigator.of(context).push<bool>(
                              MaterialPageRoute(builder: (_) => LoginScreen(provider: p)),
                            );
                            if (ok == true) await ref.read(homeProvider.notifier).afterLogin(p);
                          },
                          child: Text(l.connect),
                        ),
                );
              }),
          ]),
          _Section(l.settingsTheme),
          _Group(children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: SegmentedButton<ThemePref>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: ThemePref.system, label: Text(l.themeSystem)),
                  ButtonSegment(value: ThemePref.light, label: Text(l.themeLight)),
                  ButtonSegment(value: ThemePref.dark, label: Text(l.themeDark)),
                ],
                selected: {s.theme},
                onSelectionChanged: (v) => settings.update((x) => x.copyWith(theme: v.first)),
              ),
            ),
          ]),
          _Section(l.settingsNotifications),
          _Group(children: [
            SwitchListTile(
              title: Text(l.notifyThreshold),
              subtitle: Text(l.notifyThresholdDesc('${s.notifyPercent}')),
              value: s.notifyThreshold,
              onChanged: (v) => settings.update((x) => x.copyWith(notifyThreshold: v)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  for (final pct in AppSettings.notifyPercentChoices)
                    ButtonSegment(value: pct, label: Text('$pct%')),
                ],
                selected: {s.notifyPercent},
                onSelectionChanged: s.notifyThreshold
                    ? (v) => settings.update((x) => x.copyWith(notifyPercent: v.first))
                    : null,
              ),
            ),
            SwitchListTile(
              title: Text(l.notifyReset),
              subtitle: Text(l.notifyResetDesc),
              value: s.notifyReset,
              onChanged: (v) => settings.update((x) => x.copyWith(notifyReset: v)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
              child: Text(l.notifyLogoutNote, style: TextStyle(fontSize: 12, color: c.subtext)),
            ),
            // F19: keeps the usage in the notification shade (Android only).
            if (!Platform.isIOS)
              SwitchListTile(
                title: Text(l.statusNotif),
                subtitle: Text(l.statusNotifDesc),
                value: s.statusNotification,
                onChanged: (v) async {
                  await settings.update((x) => x.copyWith(statusNotification: v));
                  if (v) await AlertNotifier.instance.requestPermission();
                  await ref.read(repositoryProvider).updateAllWidgets();
                },
              ),
          ]),
          _Section(l.moreSection),
          _Group(children: [
            SwitchListTile(
              title: Text(l.demoMode),
              subtitle: Text(l.demoModeDesc),
              value: s.demoMode,
              onChanged: (v) => settings.update((x) => x.copyWith(demoMode: v)),
            ),
            SwitchListTile(
              title: Text(l.experimentalTitle),
              subtitle: Text(l.experimentalDesc),
              value: s.experimental,
              onChanged: (v) async {
                await settings.update((x) => x.copyWith(experimental: v));
                // The usage notification lists only the services on screen.
                await ref.read(repositoryProvider).syncStatusNotification();
              },
            ),
          ]),
          _Section(l.widgetGuide),
          _Group(children: [
            ListTile(
              leading: const Icon(Icons.widgets_outlined),
              title: Text(l.widgetGuide),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const WidgetGuideScreen())),
            ),
          ]),
          _Section(l.info),
          _Group(children: [
            ListTile(
              title: Text(l.privacyPolicy),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => InfoScreen(title: l.privacyPolicy, body: l.privacyBody, url: AppInfo.privacyUrl),
              )),
            ),
            ListTile(
              title: Text(l.disclaimerTitle),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => InfoScreen(title: l.disclaimerTitle, body: l.disclaimerBody),
              )),
            ),
            FutureBuilder<PackageInfo>(
              future: PackageInfo.fromPlatform(),
              builder: (context, snap) => ListTile(
                title: Text(l.version),
                trailing: Text(snap.data?.version ?? '', style: TextStyle(color: c.subtext)),
              ),
            ),
          ]),
          const SizedBox(height: 28),
          Center(
            child: Column(children: [
              if (AppInfo.channelName.isNotEmpty)
                Text(l.madeBy(AppInfo.channelName), style: TextStyle(color: c.subtext, fontSize: 13)),
              if (AppInfo.youtubeUrl.isNotEmpty) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => launchUrl(Uri.parse(AppInfo.youtubeUrl), mode: LaunchMode.externalApplication),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(l.watchOnYoutube),
                ),
              ],
            ]),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDisconnect(BuildContext context, WidgetRef ref, ProviderId p) async {
    final l = AppLocalizations.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.disconnectConfirmTitle(p.displayName)),
        content: Text(l.disconnectConfirmBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.cancel)),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l.disconnect)),
        ],
      ),
    );
    if (yes == true) await ref.read(homeProvider.notifier).disconnect(p);
  }
}

class _Section extends StatelessWidget {
  const _Section(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
        child: Text(text,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: context.colors.subtext)),
      );
}

class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: Column(children: children),
      );
}
