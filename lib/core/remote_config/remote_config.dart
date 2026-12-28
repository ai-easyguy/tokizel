import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/app_info.dart';
import '../providers/provider_id.dart';

/// How to read one usage window from a response (TRD §7).
class WindowSpec {
  const WindowSpec({
    required this.key,
    required this.path,
    required this.pct,
    required this.reset,
    required this.lengthMin,
    this.pctFallback,
    this.resetAfter,
    this.lengthSeconds,
  });

  factory WindowSpec.fromJson(Map<String, dynamic> j) => WindowSpec(
        key: j['key'] as String,
        path: j['path'] as String,
        pct: j['pct'] as String,
        pctFallback: j['pctFallback'] as String?,
        reset: j['reset'] as String,
        resetAfter: j['resetAfter'] as String?,
        lengthSeconds: j['lengthSeconds'] as String?,
        lengthMin: (j['lengthMin'] as num?)?.toInt() ?? 0,
      );

  final String key;
  final String path;
  final String pct;
  final String? pctFallback;
  final String reset;
  final String? resetAfter;
  final String? lengthSeconds;
  final int lengthMin;
}

/// Per-model weekly limits (Claude's `limits[]` with kind=weekly_scoped).
class ModelWindowSpec {
  const ModelWindowSpec({
    required this.path,
    required this.kindField,
    required this.kindValue,
    required this.pct,
    required this.reset,
    required this.name,
    required this.lengthMin,
    this.pctFallback,
    this.sharesPath,
    this.shareIndexField,
    this.allowanceField,
  });

  factory ModelWindowSpec.fromJson(Map<String, dynamic> j) => ModelWindowSpec(
        path: j['path'] as String,
        kindField: j['kindField'] as String,
        kindValue: j['kindValue'] as String,
        pct: j['pct'] as String,
        pctFallback: j['pctFallback'] as String?,
        reset: j['reset'] as String,
        name: j['name'] as String,
        sharesPath: j['sharesPath'] as String?,
        shareIndexField: j['shareIndexField'] as String?,
        allowanceField: j['allowanceField'] as String?,
        lengthMin: (j['lengthMin'] as num?)?.toInt() ?? 10080,
      );

  final String path;
  final String kindField;
  final String kindValue;
  final String pct;
  final String? pctFallback;
  final String reset;
  final String name;
  final String? sharesPath;
  final String? shareIndexField;
  final String? allowanceField;
  final int lengthMin;
}

class ProviderConfig {
  const ProviderConfig({
    required this.enabled,
    required this.urls,
    required this.windows,
    this.notice,
    this.planPath,
    this.modelWindows,
    this.extra = const {},
  });

  factory ProviderConfig.fromJson(Map<String, dynamic> j) => ProviderConfig(
        enabled: j['enabled'] as bool? ?? true,
        notice: j['notice'] as String?,
        urls: (j['urls'] as Map? ?? const {}).map((k, v) => MapEntry(k as String, v as String)),
        planPath: j['planPath'] as String?,
        windows: (j['windows'] as List? ?? const [])
            .map((w) => WindowSpec.fromJson(Map<String, dynamic>.from(w as Map)))
            .toList(),
        modelWindows: j['modelWindows'] == null
            ? null
            : ModelWindowSpec.fromJson(Map<String, dynamic>.from(j['modelWindows'] as Map)),
        extra: j['extra'] == null ? const {} : Map<String, dynamic>.from(j['extra'] as Map),
      );

  final bool enabled;
  final String? notice;
  final Map<String, String> urls;
  final String? planPath;
  final List<WindowSpec> windows;
  final ModelWindowSpec? modelWindows;

  /// Service-specific settings that are not URLs (Grok: which models to ask about).
  final Map<String, dynamic> extra;

  /// [name] from the config, or [fallback] (experimental services).
  Uri urlOr(String name, String fallback) => Uri.parse(urls[name] ?? fallback);

  Uri url(String name, [Map<String, String> params = const {}]) {
    var raw = urls[name];
    if (raw == null) throw StateError('config url "$name" missing');
    params.forEach((k, v) => raw = raw!.replaceAll('{$k}', Uri.encodeComponent(v)));
    return Uri.parse(raw!);
  }
}

class RemoteConfig {
  const RemoteConfig({
    required this.schema,
    required this.minAppVersion,
    required this.providers,
    this.notice,
  });

  final int schema;
  final String minAppVersion;
  final String? notice;
  final Map<ProviderId, ProviderConfig> providers;

  ProviderConfig of(ProviderId id) => providers[id]!;

  /// Parses and validates a config. Returns null if anything is off — in
  /// particular if any URL points anywhere but the provider's own host over
  /// HTTPS. A tampered config file must never be able to send login cookies
  /// to another server (TRD §7 보안 규칙).
  static RemoteConfig? tryParse(String text) {
    try {
      final j = jsonDecode(text) as Map<String, dynamic>;
      if (j['schema'] != 1) return null;
      final providersJson = j['providers'] as Map<String, dynamic>;
      final providers = <ProviderId, ProviderConfig>{};
      for (final id in ProviderId.values) {
        final pj = providersJson[id.name];
        if (pj == null) {
          // Older config files do not know the experimental services yet.
          if (id.experimental) {
            providers[id] = const ProviderConfig(enabled: true, urls: {}, windows: []);
            continue;
          }
          return null;
        }
        final pc = ProviderConfig.fromJson(Map<String, dynamic>.from(pj as Map));
        if (!id.experimental && (pc.urls.isEmpty || pc.windows.isEmpty)) return null;
        for (final raw in pc.urls.values) {
          if (!isAllowedUrl(id, raw)) return null;
        }
        providers[id] = pc;
      }
      return RemoteConfig(
        schema: 1,
        minAppVersion: j['minAppVersion'] as String? ?? '1.0.0',
        notice: j['notice'] as String?,
        providers: providers,
      );
    } catch (_) {
      return null;
    }
  }

  static bool isAllowedUrl(ProviderId id, String raw) {
    final uri = Uri.tryParse(raw.replaceAll(RegExp(r'\{[a-zA-Z]+\}'), 'x'));
    return uri != null &&
        uri.scheme == 'https' &&
        uri.host == id.host &&
        !uri.hasPort &&
        uri.userInfo.isEmpty;
  }
}

/// Loads the config: network (at most daily) → cached copy → bundled default.
class RemoteConfigService {
  RemoteConfigService(this._prefs, {Dio? dio}) : _dio = dio ?? Dio();

  static const _kCache = 'remote_config.cache';
  static const _kFetchedAt = 'remote_config.fetchedAt';

  final SharedPreferences _prefs;
  final Dio _dio;
  RemoteConfig? _memory;

  Future<RemoteConfig> get({bool force = false}) async {
    final fetchedAt = _prefs.getInt(_kFetchedAt) ?? 0;
    final stale = DateTime.now().millisecondsSinceEpoch - fetchedAt > const Duration(days: 1).inMilliseconds;
    if (force || stale) {
      final fresh = await _download();
      if (fresh != null) return _memory = fresh;
    }
    if (_memory != null) return _memory!;
    final cached = _prefs.getString(_kCache);
    if (cached != null) {
      final c = RemoteConfig.tryParse(cached);
      if (c != null) return _memory = c;
    }
    return _memory = await bundledDefault();
  }

  static Future<RemoteConfig> bundledDefault() async {
    final text = await rootBundle.loadString('assets/default_config.json');
    return RemoteConfig.tryParse(text)!;
  }

  Future<RemoteConfig?> _download() async {
    final url = AppInfo.configUrl;
    if (url == null) return null;
    try {
      final res = await _dio.get<String>(
        url,
        options: Options(
          responseType: ResponseType.plain,
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
          validateStatus: (s) => s == 200,
        ),
      );
      final text = res.data;
      if (text == null) return null;
      final parsed = RemoteConfig.tryParse(text);
      if (parsed == null) return null;
      await _prefs.setString(_kCache, text);
      await _prefs.setInt(_kFetchedAt, DateTime.now().millisecondsSinceEpoch);
      return parsed;
    } catch (_) {
      return null;
    }
  }
}
