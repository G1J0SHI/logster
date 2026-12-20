import 'dart:async';
import 'dart:developer' as developer;

import '../log_formatter.dart';
import '../log_record.dart';
import '../log_sink.dart';

/// Writes records to `dart:developer`'s [developer.log] stream (DevTools).
final class DeveloperLogSink implements LogSink {
  /// Creates a [DeveloperLogSink].
  const new({this.formatter});

  /// Optional formatter for the message body. When omitted, the message and
  /// structured fields are appended compactly.
  final LogFormatter? formatter;

  @override
  void write(LogRecord record) {
    final formattedMessage = formatter?.format(record) ?? _buildBody(record);
    developer.log(
      formattedMessage,
      time: record.timestamp,
      sequenceNumber: record.sequenceNumber,
      level: record.level.value,
      name: record.loggerName,
      error: record.error,
      stackTrace: record.stackTrace,
    );
  }

  static String _buildBody(LogRecord record) {
    if (record.fields.isEmpty && record.caller == null) {
      return record.message;
    }
    final buffer = StringBuffer(record.message);
    if (record.caller != null) {
      buffer.write(' (${record.caller})');
    }
    if (record.fields.isNotEmpty) {
      buffer.write(' | ');
      buffer.write(
        record.fields.entries
            .map((entry) => '${entry.key}=${entry.value}')
            .join(', '),
      );
    }
    return buffer.toString();
  }

  @override
  FutureOr<void> flush() {}

  @override
  FutureOr<void> close() {}
}
