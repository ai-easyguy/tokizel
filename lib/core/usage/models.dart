import '../providers/provider_id.dart';

/// What a usage window measures. The UI turns this into a localized label.
enum WindowKind { fiveHour, weekly, weeklyModel, rolling, other }

class UsageWindow {
  const UsageWindow({
    required this.key,
    required this.kind,
    required this.usedPercent,
    required this.length,
    this.resetsAt,
    this.modelName,
    this.allowancePercent,
  });

  /// Stable id: `five_hour`, `weekly`, `weekly_model:<name>`.
  final String key;
  final WindowKind kind;

  /// 0..100+ (the service's own "used" value).
  final double usedPercent;
  final DateTime? resetsAt;
  final Duration length;

  /// For [WindowKind.weeklyModel]: e.g. "Fable".
  final String? modelName;

  /// For [WindowKind.weeklyModel]: the model may use at most this % of the weekly limit.
  final double? allowancePercent;

  static WindowKind kindForKey(String key) {
    if (key == 'five_hour') return WindowKind.fiveHour;
    if (key == 'weekly') return WindowKind.weekly;
    if (key.startsWith('weekly_model:')) return WindowKind.weeklyModel;
    if (key.startsWith('rolling:')) return WindowKind.rolling;
    return WindowKind.other;
  }

  Map<String, Object?> toJson() => {
        'key': key,
        'usedPercent': usedPercent,
        'resetsAt': resetsAt?.millisecondsSinceEpoch,
        'lengthMin': length.inMinutes,
        'modelName': modelName,
        'allowancePercent': allowancePercent,
      };

  @override
  String toString() => 'UsageWindow($key, $usedPercent%, resets $resetsAt)';
}

class UsageSnapshot {
  const UsageSnapshot({
    required this.provider,
    required this.windows,
    required this.fetchedAt,
    this.planLabel,
  });

  final ProviderId provider;
  final String? planLabel;
  final List<UsageWindow> windows;
  final DateTime fetchedAt;
}

enum FetchError { unauthorized, blockedByBot, endpointChanged, network, unknown }

class FetchException implements Exception {
  const FetchException(this.error, [this.detail]);
  final FetchError error;
  final String? detail;

  @override
  String toString() => 'FetchException($error${detail == null ? '' : ': $detail'})';
}
