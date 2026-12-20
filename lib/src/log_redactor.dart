import 'log_record.dart';

/// Transforms a [LogRecord] to mask sensitive fields before delivery to sinks.
abstract interface class LogRedactor {
  /// Returns a redacted copy of [record] (or [record] itself if unchanged).
  LogRecord redact(LogRecord record);
}

/// Recursively redacts structured field values whose keys match sensitive names.
final class KeyRedactor implements LogRedactor {
  /// Creates a [KeyRedactor].
  ///
  /// Keys are matched case-insensitively after stripping `_` and `-`.
  new({
    Iterable<String> sensitiveKeys = defaultSensitiveKeys,
    this.replacement = '***',
  }) : _normalizedKeys = sensitiveKeys.map(_normalize).toSet();

  /// Commonly sensitive field names redacted by default.
  static const List<String> defaultSensitiveKeys = <String>[
    'password',
    'passwd',
    'token',
    'accessToken',
    'refreshToken',
    'idToken',
    'secret',
    'clientSecret',
    'apiKey',
    'authorization',
    'cookie',
    'setCookie',
    'creditCard',
    'ssn',
  ];

  /// Mask string substituted for redacted values.
  final String replacement;

  final Set<String> _normalizedKeys;

  @override
  LogRecord redact(LogRecord record) {
    if (record.fields.isEmpty) {
      return record;
    }
    final sanitized = _redactMap(record.fields);
    return record.copyWith(fields: sanitized);
  }

  Map<String, Object?> _redactMap(Map<Object?, Object?> input) {
    return <String, Object?>{
      for (final entry in input.entries)
        entry.key.toString(): _isSensitive(entry.key.toString())
            ? replacement
            : _redactValue(entry.value),
    };
  }

  Object? _redactValue(Object? value) {
    if (value is Map<Object?, Object?>) {
      return _redactMap(value);
    }
    if (value is List<Object?>) {
      return value.map(_redactValue).toList(growable: false);
    }
    return value;
  }

  bool _isSensitive(String key) => _normalizedKeys.contains(_normalize(key));

  static String _normalize(String key) =>
      key.toLowerCase().replaceAll('_', '').replaceAll('-', '');
}
