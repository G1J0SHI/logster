import 'dart:convert';

import 'log_level.dart';
import 'log_record.dart';

/// Formats a [LogRecord] into a string representation.
abstract interface class LogFormatter {
  /// Formats [record] as text.
  String format(LogRecord record);
}

/// Single-line, high-signal text formatter suitable for terminals and files.
final class CompactLogFormatter implements LogFormatter {
  /// Creates a [CompactLogFormatter].
  const new({this.includeTimestamp = true});

  /// Whether to prefix each line with an ISO-8601 UTC time segment.
  final bool includeTimestamp;

  @override
  String format(LogRecord record) {
    final buffer = StringBuffer();
    if (includeTimestamp) {
      buffer
        ..write(_formatTime(record.timestamp))
        ..write(' ');
    }
    buffer
      ..write('[${record.level.shortLabel}]')
      ..write(' [${record.loggerName}]')
      ..write(' ${record.message}');

    if (record.fields.isNotEmpty) {
      buffer.write(' ');
      buffer.write(
        record.fields.entries
            .map((entry) => '${entry.key}=${entry.value}')
            .join(' '),
      );
    }
    if (record.error != null) {
      buffer.write(' | error=${record.error}');
    }
    if (record.fatal) {
      buffer.write(' | fatal=true');
    }
    if (record.stackTrace != null) {
      buffer
        ..writeln()
        ..write(record.stackTrace.toString().trimRight());
    }
    return buffer.toString();
  }

  static String _formatTime(DateTime timestamp) {
    final utc = timestamp.toUtc();
    final h = utc.hour.toString().padLeft(2, '0');
    final m = utc.minute.toString().padLeft(2, '0');
    final s = utc.second.toString().padLeft(2, '0');
    final ms = utc.millisecond.toString().padLeft(3, '0');
    return '$h:$m:$s.$ms';
  }
}

/// Human-friendly multi-line formatter with optional level emojis and ANSI colors.
final class PrettyLogFormatter implements LogFormatter {
  /// Creates a [PrettyLogFormatter].
  const new({this.useEmoji = true, this.useAnsiColors = false});

  /// Whether to include severity emojis (e.g. `🐛`, `ℹ️`, `⚠️`, `❌`).
  final bool useEmoji;

  /// Whether to wrap lines with ANSI escape color codes.
  final bool useAnsiColors;

  @override
  String format(LogRecord record) {
    final badge = useEmoji ? '${_emoji(record.level)} ' : '';
    final header =
        '$badge[${record.level.label}] [${record.loggerName}]'
        '${record.caller != null ? ' (${record.caller})' : ''} '
        '${record.message}';

    final buffer = StringBuffer(_colorize(record.level, header));
    if (record.fields.isNotEmpty) {
      buffer
        ..writeln()
        ..write('  fields: ')
        ..write(
          record.fields.entries
              .map((entry) => '${entry.key}=${entry.value}')
              .join(', '),
        );
    }
    if (record.error != null) {
      buffer
        ..writeln()
        ..write('  error: ${record.error}${record.fatal ? ' (FATAL)' : ''}');
    }
    if (record.stackTrace != null) {
      final lines = record.stackTrace
          .toString()
          .trimRight()
          .split('\n')
          .map((line) => '  $line')
          .join('\n');
      buffer
        ..writeln()
        ..write(lines);
    }
    return buffer.toString();
  }

  String _colorize(LogLevel level, String text) {
    if (!useAnsiColors) {
      return text;
    }
    final code = switch (level) {
      LogLevel.trace => '\x1B[90m',
      LogLevel.debug => '\x1B[36m',
      LogLevel.info => '\x1B[32m',
      LogLevel.warning => '\x1B[33m',
      LogLevel.error => '\x1B[31m',
      LogLevel.fatal => '\x1B[35;1m',
      LogLevel.off => '',
    };
    return '$code$text\x1B[0m';
  }

  static String _emoji(LogLevel level) => switch (level) {
    LogLevel.trace => '🔍',
    LogLevel.debug => '🐛',
    LogLevel.info => 'ℹ️',
    LogLevel.warning => '⚠️',
    LogLevel.error => '❌',
    LogLevel.fatal => '💥',
    LogLevel.off => '',
  };
}

/// Emits single-line JSON strings suitable for structured log aggregation.
final class JsonLogFormatter implements LogFormatter {
  /// Creates a [JsonLogFormatter].
  const new({this.pretty = false});

  /// Whether to indent the JSON output across multiple lines.
  final bool pretty;

  static const JsonEncoder _compactEncoder = JsonEncoder();
  static const JsonEncoder _prettyEncoder = JsonEncoder.withIndent('  ');

  @override
  String format(LogRecord record) {
    final encoder = pretty ? _prettyEncoder : _compactEncoder;
    return encoder.convert(record.toJson());
  }
}
