import 'dart:async';

import 'log_filter.dart';
import 'log_level.dart';
import 'log_record.dart';
import 'log_redactor.dart';
import 'log_sink.dart';
import 'sinks/developer_log_sink.dart';

/// Callback invoked when a [LogSink] throws while handling a record.
typedef SinkErrorHandler = void Function(Object error, StackTrace stackTrace);

final class _LogsterConfig {
  new({
    required this.sinks,
    required this.filter,
    required this.redactors,
    required this.includeCaller,
    required this.ignoredCallerPatterns,
    this.rootName,
    this.onSinkError,
  });

  final List<LogSink> sinks;
  final LogFilter filter;
  final List<LogRedactor> redactors;
  final bool includeCaller;
  final List<String> ignoredCallerPatterns;
  final String? rootName;
  final SinkErrorHandler? onSinkError;
}

/// Structured, extensible logger supporting hierarchical names, filtering,
/// redaction, pluggable sinks, and sync/async timing spans.
final class Logster {
  new _(this.name, this._localConfig);

  /// Creates an isolated [Logster] instance that does not rely on global
  /// configuration (ideal for packages, plugins, and unit tests).
  factory custom({
    String name = 'App',
    List<LogSink> sinks = const <LogSink>[DeveloperLogSink()],
    LogFilter filter = const LevelFilter(LogLevel.debug),
    List<LogRedactor> redactors = const <LogRedactor>[],
    bool includeCaller = false,
    List<String> ignoredCallerPatterns = const <String>[],
    SinkErrorHandler? onSinkError,
  }) {
    return Logster._(
      name,
      _LogsterConfig(
        sinks: List<LogSink>.unmodifiable(sinks),
        filter: filter,
        redactors: List<LogRedactor>.unmodifiable(redactors),
        includeCaller: includeCaller,
        ignoredCallerPatterns: List<String>.unmodifiable(ignoredCallerPatterns),
        onSinkError: onSinkError,
      ),
    );
  }

  /// Creates a named logger backed by the global configuration.
  factory named(String name) => Logster._(name, null);

  static _LogsterConfig _globalConfig = _defaultConfig();
  static int _sequence = 0;

  /// Root logger backed by the global configuration.
  static final Logster root = Logster._('App', null);

  /// Name attached to records emitted by this logger.
  final String name;

  final _LogsterConfig? _localConfig;

  _LogsterConfig get _config => _localConfig ?? _globalConfig;

  static _LogsterConfig _defaultConfig() => _LogsterConfig(
    sinks: const <LogSink>[DeveloperLogSink()],
    filter: const LevelFilter(LogLevel.trace),
    redactors: const <LogRedactor>[],
    includeCaller: false,
    ignoredCallerPatterns: const <String>[],
  );

  /// Configures the global defaults used by [Logster.root] and [Logster.named].
  static void configure({
    String? rootName,
    List<LogSink>? sinks,
    LogFilter? filter,
    LogLevel? minLevel,
    List<LogRedactor>? redactors,
    bool? includeCaller,
    List<String>? ignoredCallerPatterns,
    SinkErrorHandler? onSinkError,
  }) {
    assert(
      filter == null || minLevel == null,
      'Provide either filter or minLevel, not both.',
    );
    final effectiveFilter =
        filter ??
        (minLevel != null ? LevelFilter(minLevel) : _globalConfig.filter);

    _globalConfig = _LogsterConfig(
      rootName: rootName ?? _globalConfig.rootName,
      sinks: List<LogSink>.unmodifiable(sinks ?? _globalConfig.sinks),
      filter: effectiveFilter,
      redactors: List<LogRedactor>.unmodifiable(
        redactors ?? _globalConfig.redactors,
      ),
      includeCaller: includeCaller ?? _globalConfig.includeCaller,
      ignoredCallerPatterns: List<String>.unmodifiable(
        ignoredCallerPatterns ?? _globalConfig.ignoredCallerPatterns,
      ),
      onSinkError: onSinkError ?? _globalConfig.onSinkError,
    );
  }

  /// Restores global configuration and sequence counter to their defaults.
  static void reset() {
    _globalConfig = _defaultConfig();
    _sequence = 0;
  }

  /// Returns a child logger scoped as `'$name.$segment'`.
  Logster child(String segment) => Logster._('$name.$segment', _localConfig);

  /// Logs a [LogLevel.trace] message.
  void trace(
    Object? message, {
    String? name,
    Map<String, Object?> fields = const <String, Object?>{},
    Object? error,
    StackTrace? stackTrace,
  }) {
    log(
      LogLevel.trace,
      message,
      name: name,
      fields: fields,
      error: error,
      stackTrace: stackTrace,
    );
  }

  /// Logs a [LogLevel.debug] message.
  void debug(
    Object? message, {
    String? name,
    Map<String, Object?> fields = const <String, Object?>{},
    Object? error,
    StackTrace? stackTrace,
  }) {
    log(
      LogLevel.debug,
      message,
      name: name,
      fields: fields,
      error: error,
      stackTrace: stackTrace,
    );
  }

  /// Logs a [LogLevel.info] message.
  void info(
    Object? message, {
    String? name,
    Map<String, Object?> fields = const <String, Object?>{},
    Object? error,
    StackTrace? stackTrace,
  }) {
    log(
      LogLevel.info,
      message,
      name: name,
      fields: fields,
      error: error,
      stackTrace: stackTrace,
    );
  }

  /// Logs a [LogLevel.warning] message.
  void warning(
    Object? message, {
    String? name,
    Map<String, Object?> fields = const <String, Object?>{},
    Object? error,
    StackTrace? stackTrace,
  }) {
    log(
      LogLevel.warning,
      message,
      name: name,
      fields: fields,
      error: error,
      stackTrace: stackTrace,
    );
  }

  /// Logs a [LogLevel.error] message.
  void error(
    Object? message, {
    String? name,
    Map<String, Object?> fields = const <String, Object?>{},
    Object? error,
    StackTrace? stackTrace,
    bool fatal = false,
  }) {
    log(
      LogLevel.error,
      message,
      name: name,
      fields: fields,
      error: error,
      stackTrace: stackTrace,
      fatal: fatal,
    );
  }

  /// Logs a [LogLevel.fatal] message with `fatal: true`.
  void fatal(
    Object? message, {
    String? name,
    Map<String, Object?> fields = const <String, Object?>{},
    Object? error,
    StackTrace? stackTrace,
  }) {
    log(
      LogLevel.fatal,
      message,
      name: name,
      fields: fields,
      error: error,
      stackTrace: stackTrace,
      fatal: true,
    );
  }

  /// Emits a log entry at [level].
  void log(
    LogLevel level,
    Object? message, {
    String? name,
    Map<String, Object?> fields = const <String, Object?>{},
    Object? error,
    StackTrace? stackTrace,
    bool fatal = false,
  }) {
    if (level == LogLevel.off) {
      return;
    }

    final config = _config;
    final resolvedName = _resolveName(name, config);

    var record = LogRecord(
      timestamp: DateTime.now().toUtc(),
      level: level,
      loggerName: resolvedName,
      message: message?.toString() ?? 'null',
      fields: fields,
      error: error,
      stackTrace: stackTrace,
      fatal: fatal || level == LogLevel.fatal,
      sequenceNumber: ++_sequence,
      caller: config.includeCaller
          ? _captureCaller(config.ignoredCallerPatterns)
          : null,
    );

    if (!config.filter.shouldLog(record)) {
      return;
    }

    for (final redactor in config.redactors) {
      record = redactor.redact(record);
    }

    for (final sink in config.sinks) {
      try {
        sink.write(record);
      } catch (sinkError, sinkStack) {
        config.onSinkError?.call(sinkError, sinkStack);
      }
    }
  }

  /// Runs [action] (sync or async), logs its elapsed duration, and rethrows
  /// any error after logging it.
  FutureOr<T> measure<T>(
    String operation,
    FutureOr<T> Function() action, {
    LogLevel level = LogLevel.info,
    LogLevel errorLevel = LogLevel.error,
    Map<String, Object?> fields = const <String, Object?>{},
  }) {
    final stopwatch = Stopwatch()..start();
    try {
      final result = action();
      if (result is Future<T>) {
        return result.then(
          (value) {
            stopwatch.stop();
            log(
              level,
              '$operation completed in ${stopwatch.elapsedMilliseconds}ms',
              fields: <String, Object?>{
                ...fields,
                'operation': operation,
                'durationMs': stopwatch.elapsedMilliseconds,
              },
            );
            return value;
          },
          onError: (Object err, StackTrace stack) {
            stopwatch.stop();
            log(
              errorLevel,
              '$operation failed after ${stopwatch.elapsedMilliseconds}ms',
              fields: <String, Object?>{
                ...fields,
                'operation': operation,
                'durationMs': stopwatch.elapsedMilliseconds,
              },
              error: err,
              stackTrace: stack,
            );
            Error.throwWithStackTrace(err, stack);
          },
        );
      }
      stopwatch.stop();
      log(
        level,
        '$operation completed in ${stopwatch.elapsedMilliseconds}ms',
        fields: <String, Object?>{
          ...fields,
          'operation': operation,
          'durationMs': stopwatch.elapsedMilliseconds,
        },
      );
      return result;
    } catch (err, stack) {
      stopwatch.stop();
      log(
        errorLevel,
        '$operation failed after ${stopwatch.elapsedMilliseconds}ms',
        fields: <String, Object?>{
          ...fields,
          'operation': operation,
          'durationMs': stopwatch.elapsedMilliseconds,
        },
        error: err,
        stackTrace: stack,
      );
      rethrow;
    }
  }

  /// Flushes all configured sinks.
  Future<void> flush() async {
    for (final sink in _config.sinks) {
      try {
        await sink.flush();
      } catch (sinkError, sinkStack) {
        _config.onSinkError?.call(sinkError, sinkStack);
      }
    }
  }

  /// Closes all configured sinks.
  Future<void> close() async {
    for (final sink in _config.sinks) {
      try {
        await sink.close();
      } catch (sinkError, sinkStack) {
        _config.onSinkError?.call(sinkError, sinkStack);
      }
    }
  }

  String _resolveName(String? override, _LogsterConfig config) {
    final target = override ?? name;
    final prefix = config.rootName;
    if (prefix == null || prefix.isEmpty) {
      return target;
    }
    if (target == prefix || target.startsWith('$prefix.')) {
      return target;
    }
    return '$prefix:$target';
  }

  static String? _captureCaller(List<String> ignoredPatterns) {
    final frames = StackTrace.current.toString().split('\n');
    for (final frame in frames) {
      if (frame.contains('package:logster/') ||
          frame.contains('logster/lib/src/') ||
          frame.contains('dart:core') ||
          frame.contains('dart:async') ||
          ignoredPatterns.any(frame.contains)) {
        continue;
      }
      final match = RegExp(r'\(([^)]+)\)').firstMatch(frame);
      if (match != null) {
        return match.group(1);
      }
      final trimmed = frame.trim();
      if (trimmed.isNotEmpty) {
        return trimmed;
      }
    }
    return null;
  }
}
