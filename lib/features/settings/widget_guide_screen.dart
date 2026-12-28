import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';

/// PRD §4.5 위젯 설정 방법: three steps with simple drawn illustrations.
class WidgetGuideScreen extends StatelessWidget {
  const WidgetGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(title: Text(l.widgetGuide)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _Step(n: 1, title: l.guideStep1Title, body: l.guideStep1Body, art: const _AddArt()),
          _Step(n: 2, title: l.guideStep2Title, body: l.guideStep2Body, art: const _StackArt()),
          _Step(n: 3, title: l.guideStep3Title, body: l.guideStep3Body, art: const _SwipeArt()),
          const SizedBox(height: 8),
          Text(l.guideNote, style: TextStyle(fontSize: 12, color: c.subtext)),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.n, required this.title, required this.body, required this.art});
  final int n;
  final String title, body;
  final Widget art;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                CircleAvatar(
                  radius: 13,
                  backgroundColor: c.accent,
                  child: Text('$n', style: TextStyle(color: c.onAccent, fontWeight: FontWeight.w800, fontSize: 13)),
                ),
                const SizedBox(width: 10),
                Text(title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: c.text)),
              ]),
              const SizedBox(height: 10),
              Text(body, style: TextStyle(fontSize: 14, height: 1.5, color: c.subtext)),
              const SizedBox(height: 14),
              Center(child: art),
            ],
          ),
        ),
      ),
    );
  }
}

/// A tiny mock of the 2×2 widget used in the illustrations.
class _MiniWidget extends StatelessWidget {
  const _MiniWidget({required this.name, required this.a, required this.b});
  final String name;
  final double a, b;

  @override
  Widget build(BuildContext context) {
    Widget bar(double v, Color color) => ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(value: v, minHeight: 5, color: color, backgroundColor: const Color(0xFF333333)),
        );
    return Container(
      width: 110,
      height: 110,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: const Color(0xFF1A1A1A), borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
          bar(a, AppColors.dark.ok),
          bar(b, AppColors.dark.mid),
        ],
      ),
    );
  }
}

class _AddArt extends StatelessWidget {
  const _AddArt();

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.touch_app_outlined, size: 36, color: context.colors.subtext),
          const SizedBox(width: 12),
          const Icon(Icons.arrow_forward_rounded),
          const SizedBox(width: 12),
          const _MiniWidget(name: 'Claude', a: 0.21, b: 0.55),
        ],
      );
}

class _StackArt extends StatelessWidget {
  const _StackArt();

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 140,
        height: 125,
        child: Stack(children: [
          const Positioned(left: 22, top: 0, child: Opacity(opacity: 0.5, child: _MiniWidget(name: 'ChatGPT', a: 0.1, b: 0.3))),
          const Positioned(left: 0, top: 12, child: _MiniWidget(name: 'Claude', a: 0.21, b: 0.55)),
          Positioned(
            right: 0,
            bottom: 0,
            child: Icon(Icons.layers_outlined, size: 30, color: context.colors.text),
          ),
        ]),
      );
}

class _SwipeArt extends StatelessWidget {
  const _SwipeArt();

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _MiniWidget(name: 'Claude', a: 0.21, b: 0.55),
          const SizedBox(width: 10),
          Icon(Icons.swipe_outlined, size: 30, color: context.colors.text),
          const SizedBox(width: 10),
          const _MiniWidget(name: 'ChatGPT', a: 0.1, b: 0.3),
        ],
      );
}
