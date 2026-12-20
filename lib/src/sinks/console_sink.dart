import 'dart:async';

import '../log_formatter.dart';
import '../log_record.dart';
import '../log_sink.dart';

/// Formats records and writes them to an output callback (defaults to
/// `Zone.current.print`, making it compatible with VM, Web, and Wasm).
final class ConsoleLogSink implements LogSink {
  /// Creates a [ConsoleLogSink].
  const new({this.formatter = const PrettyLogFormatter(), this._output});

  /// Formatter used to render each [LogRecord].
  final LogFormatter formatter;

  final void Function(String line)? _output;

  @override
  void write(LogRecord record) {
    final line = formatter.format(record);
    final out = _output;
    if (out != null) {
      out(line);
    } else {
      Zone.current.print(line);
    }
  }

  @override
  FutureOr<void> flush() {}

  @override
  FutureOr<void> close() {}
}
