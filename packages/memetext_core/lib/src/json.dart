/// Runs [build], reporting invalid values as [FormatException].
T guard<T>(T Function() build) {
  try {
    return build();
  } on ArgumentError catch (e) {
    throw FormatException('invalid data: ${e.message}');
  }
}

/// [value] as a JSON object.
Map<String, Object?> asMap(Object? value, String what) =>
    value is Map<String, Object?>
        ? value
        : throw FormatException('$what must be an object');

/// A list field, empty when absent.
List<Object?> readList(Map<String, Object?> m, String key) {
  final v = m[key] ?? const <Object?>[];
  return v is List ? v : throw FormatException('$key must be a list');
}

/// A string field.
String readString(Map<String, Object?> m, String key, [String? fallback]) {
  final v = m[key] ?? fallback;
  return v is String ? v : throw FormatException('$key must be a string');
}

/// A finite number field.
double readNumber(Map<String, Object?> m, String key, [double? fallback]) {
  final v = m[key] ?? fallback;
  return v is num && v.isFinite
      ? v.toDouble()
      : throw FormatException('$key must be a finite number');
}

/// A boolean field.
bool readBool(Map<String, Object?> m, String key, bool fallback) {
  final v = m[key] ?? fallback;
  return v is bool ? v : throw FormatException('$key must be a boolean');
}

/// A 32-bit ARGB color field.
int readColor(Map<String, Object?> m, String key, int fallback) {
  final v = m[key] ?? fallback;
  return v is int && v >= 0 && v <= 0xFFFFFFFF
      ? v
      : throw FormatException('$key must be an ARGB integer');
}

/// An enum field stored by name.
T readEnum<T extends Enum>(
    Map<String, Object?> m, String key, List<T> values, T fallback) {
  final v = m[key];
  if (v == null) return fallback;
  for (final e in values) {
    if (e.name == v) return e;
  }
  throw FormatException('unknown $key: $v');
}
