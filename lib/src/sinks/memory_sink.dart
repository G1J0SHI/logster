import 'dart:async';
import 'dart:collection';

import '../log_formatter.dart';
import '../log_level.dart';
import '../log_record.dart';
import '../log_sink.dart';

/// Bounded in-memory ring-buffer sink for tests, debug overlays, and bug
/// report attachments.
final class MemoryLogSink implements LogSink {
  /// Creates a [MemoryLogSink] keeping up to [capacity] most recent records.
  new({this.capacity = 500})
    : assert(capacity > 0, 'capacity must be greater than zero');

  /// Maximum number of records retained before evicting the oldest entry.
  final int capacity;

  final Queue<LogRecord> _buffer = Queue<LogRecord>();

  /// Snapshot of retained records in chronological order.
  List<LogRecord> get records => List<LogRecord>.unmodifiable(_buffer);

  /// Returns retained records whose level is at least [minLevel].
  List<LogRecord> whereLevel(LogLevel minLevel) => _buffer
      .where((record) => record.level.isAtLeast(minLevel))
      .toList(growable: false);

  /// Exports retained records as a newline-joined string using [formatter].
  String exportText({LogFormatter formatter = const CompactLogFormatter()}) =>
      _buffer.map(formatter.format).join('\n');

  /// Removes all buffered records.
  void clear() => _buffer.clear();

  @override
  void write(LogRecord record) {
    if (_buffer.length >= capacity) {
      _buffer.removeFirst();
    }
    _buffer.addLast(record);
  }

  @override
  FutureOr<void> flush() {}

  @override
  FutureOr<void> close() {}
}
