import 'log_level.dart';

/// An immutable structured log entry passed from a logger to sinks.
final class LogRecord {
  /// Creates an immutable [LogRecord].
  new({
    required this.timestamp,
    required this.level,
    required this.loggerName,
    required this.message,
    Map<String, Object?> fields = const <String, Object?>{},
    this.error,
    this.stackTrace,
    this.fatal = false,
    this.sequenceNumber = 0,
    this.caller,
  }) : fields = Map<String, Object?>.unmodifiable(fields);

  /// UTC timestamp recorded when the event was created.
  final DateTime timestamp;

  /// Severity level of the entry.
  final LogLevel level;

  /// Hierarchical logger name (e.g. `'AppInitializer'` or `'Network.Auth'`).
  final String loggerName;

  /// Primary human-readable message.
  final String message;

  /// Structured key/value metadata attached to the entry.
  final Map<String, Object?> fields;

  /// Optional error or exception associated with the entry.
  final Object? error;

  /// Optional stack trace captured with the entry.
  final StackTrace? stackTrace;

  /// Whether this entry represents a fatal failure.
  final bool fatal;

  /// Monotonically increasing sequence number for ordering entries.
  final int sequenceNumber;

  /// Optional caller hint captured when caller tracking is enabled.
  final String? caller;

  /// Returns a copy of this record with the specified properties replaced.
  LogRecord copyWith({
    DateTime? timestamp,
    LogLevel? level,
    String? loggerName,
    String? message,
    Map<String, Object?>? fields,
    Object? error,
    StackTrace? stackTrace,
    bool? fatal,
    int? sequenceNumber,
    String? caller,
  }) {
    return LogRecord(
      timestamp: timestamp ?? this.timestamp,
      level: level ?? this.level,
      loggerName: loggerName ?? this.loggerName,
      message: message ?? this.message,
      fields: fields ?? this.fields,
      error: error ?? this.error,
      stackTrace: stackTrace ?? this.stackTrace,
      fatal: fatal ?? this.fatal,
      sequenceNumber: sequenceNumber ?? this.sequenceNumber,
      caller: caller ?? this.caller,
    );
  }

  /// Converts this record into a JSON-encodable map.
  Map<String, Object?> toJson() {
    return <String, Object?>{
      'timestamp': timestamp.toUtc().toIso8601String(),
      'level': level.label,
      'logger': loggerName,
      'message': message,
      if (fields.isNotEmpty) 'fields': _sanitizeMap(fields),
      if (caller != null) 'caller': caller,
      if (error != null) 'error': error.toString(),
      if (stackTrace != null) 'stackTrace': stackTrace.toString(),
      if (fatal) 'fatal': true,
      'seq': sequenceNumber,
    };
  }

  static Map<String, Object?> _sanitizeMap(Map<String, Object?> source) {
    return <String, Object?>{
      for (final entry in source.entries)
        entry.key: _sanitizeValue(entry.value),
    };
  }

  static Object? _sanitizeValue(Object? value) {
    if (value == null || value is num || value is bool || value is String) {
      return value;
    }
    if (value is DateTime) {
      return value.toUtc().toIso8601String();
    }
    if (value is Duration) {
      return value.inMilliseconds;
    }
    if (value is Map) {
      return <String, Object?>{
        for (final entry in value.entries)
          entry.key.toString(): _sanitizeValue(entry.value),
      };
    }
    if (value is Iterable) {
      return value.map(_sanitizeValue).toList(growable: false);
    }
    return value.toString();
  }
}
