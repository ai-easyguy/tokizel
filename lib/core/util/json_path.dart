/// Small helpers to read service responses by dotted path, so field names can
/// come from the remote config instead of being compiled in.
library;

/// Reads `a.b.0.c` from decoded JSON. Returns null when any step is missing.
dynamic readPath(dynamic json, String? path) {
  if (path == null || path.isEmpty) return json;
  dynamic cur = json;
  for (final part in path.split('.')) {
    if (cur is Map) {
      cur = cur[part];
    } else if (cur is List) {
      final i = int.tryParse(part);
      if (i == null || i < 0 || i >= cur.length) return null;
      cur = cur[i];
    } else {
      return null;
    }
    if (cur == null) return null;
  }
  return cur;
}

double? asDouble(dynamic v) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

/// Accepts ISO-8601 strings, epoch seconds or epoch milliseconds.
DateTime? asTime(dynamic v) {
  if (v == null) return null;
  if (v is String) {
    final asNum = num.tryParse(v);
    if (asNum != null) return asTime(asNum);
    return DateTime.tryParse(v)?.toUtc();
  }
  if (v is num) {
    final ms = v < 1e12 ? (v * 1000).round() : v.round();
    return DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
  }
  return null;
}
