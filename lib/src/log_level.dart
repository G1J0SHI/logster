/// Severity level for a log record, ordered from least to most severe.
enum LogLevel implements Comparable<LogLevel> {
  /// Fine-grained diagnostic tracing (value `300`).
  trace(300, 'TRACE', 'T'),

  /// Development and debugging details (value `500`).
  debug(500, 'DEBUG', 'D'),

  /// Informational lifecycle and milestone events (value `800`).
  info(800, 'INFO', 'I'),

  /// Recoverable anomalies or degraded behavior (value `900`).
  warning(900, 'WARN', 'W'),

  /// Errors that prevented an operation from succeeding (value `1000`).
  error(1000, 'ERROR', 'E'),

  /// Unrecoverable or critical application failures (value `1200`).
  fatal(1200, 'FATAL', 'F'),

  /// Sentinel level that disables all logging output.
  off(2000, 'OFF', '-');

  new(this.value, this.label, this.shortLabel);

  /// Numeric severity aligned with `dart:developer`'s `log(level: ...)` scale.
  final int value;

  /// Uppercase human-readable label (e.g. `'WARN'`).
  final String label;

  /// Single-character compact badge (e.g. `'W'`).
  final String shortLabel;

  /// Returns `true` when this level is at least as severe as [minimum].
  bool isAtLeast(LogLevel minimum) =>
      this != LogLevel.off && value >= minimum.value;

  @override
  int compareTo(LogLevel other) => value.compareTo(other.value);
}
