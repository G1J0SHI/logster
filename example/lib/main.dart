import 'package:logster/logster.dart';

Future<void> main() async {
  final memory = MemoryLogSink(capacity: 100);

  Logster.configure(
    rootName: 'DemoApp',
    minLevel: LogLevel.debug,
    redactors: <LogRedactor>[KeyRedactor()],
    sinks: <LogSink>[
      const ConsoleLogSink(formatter: PrettyLogFormatter(useAnsiColors: true)),
      memory,
      // Send only errors/fatals to an external backend (e.g., Crashlytics/Sentry):
      FilteredLogSink(
        filter: const LevelFilter(LogLevel.error),
        sink: CallbackLogSink((record) {
          // FirebaseCrashlytics.instance.recordError(
          //   record.error ?? record.message,
          //   record.stackTrace,
          //   fatal: record.fatal,
          // );
        }),
      ),
    ],
  );

  final log = Logster.named('Bootstrap');

  await log.measure('init_storage', () async {
    await Future<void>.delayed(const Duration(milliseconds: 25));
  });

  log.info(
    'User authenticated',
    fields: <String, Object?>{
      'userId': 'u_104',
      'token': 'super-secret-jwt', // Redacted automatically by KeyRedactor
    },
  );

  final total = <int>[10, 20, 30].logs.reduce((a, b) => a + b);
  total.logAs('Total', level: LogLevel.info);

  log.warning('Retrying request', fields: <String, Object?>{'attempt': 2});

  // Export recent structured logs for bug reports or tests:
  final jsonLines = memory.exportText(formatter: const JsonLogFormatter());
  Logster.named('Diagnostics')
      .debug('Captured ${jsonLines.split('\n').length} entries');
}
