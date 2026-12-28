import 'package:material_ui/material_ui.dart';

import '../core/usage/pace_calculator.dart';

/// Color tokens (TRD §13), taken from the app icon: cream, navy and jelly blue.
/// Status colors stay on bars and chips.
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.bg,
    required this.card,
    required this.text,
    required this.subtext,
    required this.ok,
    required this.mid,
    required this.warn,
    required this.danger,
    required this.track,
    required this.banner,
    required this.bannerText,
    required this.accent,
    required this.onAccent,
  });

  final Color bg, card, text, subtext, ok, mid, warn, danger, track, banner, bannerText;

  /// Buttons, selected tab, switches: the jelly blue of the icon.
  final Color accent, onAccent;

  static const light = AppColors(
    bg: Color(0xFFFFF8EC),
    card: Color(0xFFFFFFFF),
    text: Color(0xFF1E2A55),
    subtext: Color(0xFF6E7591),
    ok: Color(0xFF22A05B),
    mid: Color(0xFF3D5AFE),
    warn: Color(0xFFF08C00),
    danger: Color(0xFFE03131),
    track: Color(0xFFECE4D3),
    banner: Color(0xFFE8ECFF),
    bannerText: Color(0xFF1E2A55),
    accent: Color(0xFF3D5AFE),
    onAccent: Color(0xFFFFFFFF),
  );

  static const dark = AppColors(
    bg: Color(0xFF121A3A),
    card: Color(0xFF1E2A55),
    text: Color(0xFFF4F1EA),
    subtext: Color(0xFFA3AACB),
    ok: Color(0xFF34C26F),
    mid: Color(0xFF7B8CFF),
    warn: Color(0xFFFFA62B),
    danger: Color(0xFFFF5C5C),
    track: Color(0xFF2E3C70),
    banner: Color(0xFF2A3770),
    bannerText: Color(0xFFE8ECFF),
    accent: Color(0xFF7B8CFF),
    onAccent: Color(0xFF121A3A),
  );

  Color forLevel(UsageLevel level) => switch (level) {
        UsageLevel.ok => ok,
        UsageLevel.mid => mid,
        UsageLevel.warn => warn,
        UsageLevel.danger => danger,
      };

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) => t < 0.5 ? this : (other as AppColors? ?? this);
}

ThemeData buildTheme(Brightness b) {
  final c = b == Brightness.dark ? AppColors.dark : AppColors.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: c.accent,
    brightness: b,
  ).copyWith(surface: c.bg, onSurface: c.text, primary: c.accent, onPrimary: c.onAccent);
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    colorScheme: scheme,
    scaffoldBackgroundColor: c.bg,
    appBarTheme: AppBarTheme(
      backgroundColor: c.bg,
      foregroundColor: c.text,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: c.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    dividerTheme: DividerThemeData(color: c.track, thickness: 1, space: 1),
    extensions: [c],
  );
}

extension AppColorsX on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
