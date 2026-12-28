import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../providers/provider_id.dart';

class StoredCookie {
  const StoredCookie(this.name, this.value);
  final String name;
  final String value;

  Map<String, String> toJson() => {'name': name, 'value': value};
  factory StoredCookie.fromJson(Map<String, dynamic> j) =>
      StoredCookie(j['name'] as String, j['value'] as String);
}

/// The logged-in web session for one provider. Never logged, never sent
/// anywhere but the provider's own host (TRD §5.2, §8).
class SessionData {
  SessionData({
    required this.cookies,
    required this.userAgent,
    this.orgId,
    this.planLabel,
    this.planCheckedAt,
    DateTime? savedAt,
  }) : savedAt = savedAt ?? DateTime.now();

  List<StoredCookie> cookies;
  final String userAgent;
  String? orgId;
  String? planLabel;
  DateTime? planCheckedAt;
  final DateTime savedAt;

  String get cookieHeader => cookies.map((c) => '${c.name}=${c.value}').join('; ');

  /// Applies `Set-Cookie` headers from a response (session extension).
  /// Returns true if anything changed.
  bool applySetCookies(List<String> headers) {
    var changed = false;
    for (final h in headers) {
      final first = h.split(';').first;
      final eq = first.indexOf('=');
      if (eq <= 0) continue;
      final name = first.substring(0, eq).trim();
      final value = first.substring(eq + 1).trim();
      final lower = h.toLowerCase();
      final deleted = value.isEmpty ||
          lower.contains('max-age=0') ||
          lower.contains('expires=thu, 01 jan 1970');
      final idx = cookies.indexWhere((c) => c.name == name);
      if (deleted) {
        if (idx >= 0) {
          cookies.removeAt(idx);
          changed = true;
        }
      } else if (idx < 0) {
        cookies.add(StoredCookie(name, value));
        changed = true;
      } else if (cookies[idx].value != value) {
        cookies[idx] = StoredCookie(name, value);
        changed = true;
      }
    }
    return changed;
  }

  Map<String, Object?> toJson() => {
        'cookies': cookies.map((c) => c.toJson()).toList(),
        'userAgent': userAgent,
        'orgId': orgId,
        'planLabel': planLabel,
        'planCheckedAt': planCheckedAt?.millisecondsSinceEpoch,
        'savedAt': savedAt.millisecondsSinceEpoch,
      };

  factory SessionData.fromJson(Map<String, dynamic> j) => SessionData(
        cookies: (j['cookies'] as List)
            .map((c) => StoredCookie.fromJson(Map<String, dynamic>.from(c as Map)))
            .toList(),
        userAgent: j['userAgent'] as String,
        orgId: j['orgId'] as String?,
        planLabel: j['planLabel'] as String?,
        planCheckedAt: j['planCheckedAt'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(j['planCheckedAt'] as int),
        savedAt: DateTime.fromMillisecondsSinceEpoch(j['savedAt'] as int),
      );
}

/// Keystore-backed encrypted storage for sessions (no plain prefs, no files).
class SessionStore {
  SessionStore([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  String _key(ProviderId p) => 'session.${p.name}';

  Future<SessionData?> read(ProviderId p) async {
    try {
      final raw = await _storage.read(key: _key(p));
      if (raw == null) return null;
      return SessionData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> write(ProviderId p, SessionData s) =>
      _storage.write(key: _key(p), value: jsonEncode(s.toJson()));

  Future<void> delete(ProviderId p) => _storage.delete(key: _key(p));

  Future<bool> has(ProviderId p) async => (await read(p)) != null;
}
