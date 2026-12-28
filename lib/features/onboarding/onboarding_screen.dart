import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_info.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/background/background.dart';
import '../../core/notifications/notifier.dart';
import '../../l10n/app_localizations.dart';

/// PRD §4.2: one page, three promises, one disclaimer checkbox.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  bool _agreed = false;

  Future<void> _start() async {
    await AlertNotifier.instance.requestPermission();
    await BackgroundScheduler.schedule();
    await ref.read(settingsProvider.notifier).update((s) => s.copyWith(onboardingDone: true));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    final name = Localizations.localeOf(context).languageCode == 'ko' ? AppInfo.appName : AppInfo.appNameEn;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.asset('assets/app_icon.png', width: 72, height: 72),
              ),
              const SizedBox(height: 24),
              Text(name, style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: c.text)),
              const SizedBox(height: 6),
              Text(l.tagline, style: TextStyle(fontSize: 17, color: c.subtext)),
              const SizedBox(height: 36),
              _Promise(icon: Icons.phone_android_rounded, text: l.promiseLocal),
              _Promise(icon: Icons.cloud_off_rounded, text: l.promiseNoServer),
              _Promise(icon: Icons.favorite_border_rounded, text: l.promiseFree),
              const Spacer(),
              Material(
                color: c.card,
                borderRadius: BorderRadius.circular(16),
                child: CheckboxListTile(
                  value: _agreed,
                  onChanged: (v) => setState(() => _agreed = v ?? false),
                  controlAffinity: ListTileControlAffinity.leading,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  title: Text(l.disclaimerCheck, style: TextStyle(fontSize: 14, color: c.text)),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: _agreed ? _start : null,
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: Text(l.start, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Promise extends StatelessWidget {
  const _Promise({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        children: [
          Icon(icon, color: c.text, size: 24),
          const SizedBox(width: 14),
          Expanded(child: Text(text, style: TextStyle(fontSize: 16, color: c.text))),
        ],
      ),
    );
  }
}
