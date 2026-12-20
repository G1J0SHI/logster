import 'log_level.dart';
import 'logger.dart';

/// Quick inline logging extensions for any Dart object.
extension LogsterObjectExtension<T extends Object?> on T {
  /// Logs this object via [Logster.root] with a clean type label and returns
  /// `this` so it can be used either as a statement (`value.logs;`) or inline
  /// in an expression (`return value.logs;`).
  T get logs => logAs(_friendlyTypeName(this));

  /// Logs this object via [Logster.root] under [tag] at [level] and returns
  /// `this`.
  T logAs(String tag, {LogLevel level = LogLevel.debug}) {
    Logster.root.log(level, this, name: tag);
    return this;
  }
}

String _friendlyTypeName(Object? value) {
  if (value == null) {
    return 'Null';
  }
  if (value is Set<Object?>) {
    return 'Set';
  }
  if (value is Map<Object?, Object?>) {
    return 'Map';
  }
  return value.runtimeType.toString();
}
