import 'log_level.dart';
import 'log_record.dart';

/// Determines whether a [LogRecord] should be emitted.
abstract interface class LogFilter {
  /// Returns `true` if [record] should pass through to sinks.
  bool shouldLog(LogRecord record);
}

/// Allows records whose severity is at or above [minLevel].
final class LevelFilter implements LogFilter {
  /// Creates a [LevelFilter] with the given [minLevel].
  const new(this.minLevel);

  /// Minimum severity allowed through the filter.
  final LogLevel minLevel;

  @override
  bool shouldLog(LogRecord record) => record.level.isAtLeast(minLevel);
}

/// Filters records based on their logger name.
final class TagFilter implements LogFilter {
  /// Creates a [TagFilter] allowing only exact matches or prefixes in [allow]
  /// and excluding entries matching [deny].
  const new({this.allow = const <String>{}, this.deny = const <String>{}});

  /// Logger names (or prefixes) explicitly allowed. Empty allows all.
  final Set<String> allow;

  /// Logger names (or prefixes) explicitly denied.
  final Set<String> deny;

  @override
  bool shouldLog(LogRecord record) {
    final name = record.loggerName;
    if (deny.any((pattern) => _matches(name, pattern))) {
      return false;
    }
    if (allow.isEmpty) {
      return true;
    }
    return allow.any((pattern) => _matches(name, pattern));
  }

  static bool _matches(String name, String pattern) =>
      name == pattern || name.startsWith('$pattern.');
}

/// Filters records using an arbitrary predicate function.
final class PredicateFilter implements LogFilter {
  /// Creates a [PredicateFilter] wrapping [predicate].
  const new(this.predicate);

  /// Callback returning `true` for records that should be emitted.
  final bool Function(LogRecord record) predicate;

  @override
  bool shouldLog(LogRecord record) => predicate(record);
}

/// Combines multiple [LogFilter]s using logical AND semantics.
final class CompositeFilter implements LogFilter {
  /// Creates a [CompositeFilter] requiring every filter in [filters] to pass.
  const new(this.filters);

  /// Child filters evaluated in order.
  final List<LogFilter> filters;

  @override
  bool shouldLog(LogRecord record) {
    for (final filter in filters) {
      if (!filter.shouldLog(record)) {
        return false;
      }
    }
    return true;
  }
}
