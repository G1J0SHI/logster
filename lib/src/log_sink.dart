import 'dart:async';

import 'log_filter.dart';
import 'log_record.dart';

/// Destination that receives emitted [LogRecord] entries.
abstract interface class LogSink {
  /// Writes a single [record] to this sink.
  void write(LogRecord record);

  /// Flushes any buffered entries.
  FutureOr<void> flush();

  /// Releases resources held by this sink.
  FutureOr<void> close();
}

/// Fans out records to multiple child [LogSink]s.
final class MultiLogSink implements LogSink {
  /// Creates a [MultiLogSink] forwarding to [sinks].
  new(Iterable<LogSink> sinks) : _sinks = List<LogSink>.unmodifiable(sinks);

  final List<LogSink> _sinks;

  @override
  void write(LogRecord record) {
    for (final sink in _sinks) {
      sink.write(record);
    }
  }

  @override
  Future<void> flush() async {
    for (final sink in _sinks) {
      await sink.flush();
    }
  }

  @override
  Future<void> close() async {
    for (final sink in _sinks) {
      await sink.close();
    }
  }
}

/// Adapter sink delegating each record to a callback (ideal for Crashlytics,
/// Sentry, OpenTelemetry, or custom integrations without extra dependencies).
final class CallbackLogSink implements LogSink {
  /// Creates a [CallbackLogSink].
  const new(this._onRecord, {this._onFlush, this._onClose});

  final void Function(LogRecord record) _onRecord;
  final FutureOr<void> Function()? _onFlush;
  final FutureOr<void> Function()? _onClose;

  @override
  void write(LogRecord record) => _onRecord(record);

  @override
  FutureOr<void> flush() => _onFlush?.call();

  @override
  FutureOr<void> close() => _onClose?.call();
}

/// Wraps a [LogSink] so it only receives records passing [filter].
final class FilteredLogSink implements LogSink {
  /// Creates a [FilteredLogSink] wrapping [sink] with [filter].
  const new({required this.sink, required this.filter});

  /// Underlying sink receiving accepted records.
  final LogSink sink;

  /// Filter evaluated before forwarding to [sink].
  final LogFilter filter;

  @override
  void write(LogRecord record) {
    if (filter.shouldLog(record)) {
      sink.write(record);
    }
  }

  @override
  FutureOr<void> flush() => sink.flush();

  @override
  FutureOr<void> close() => sink.close();
}
