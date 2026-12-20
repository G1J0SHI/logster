import 'dart:convert';

import 'package:logster/logster.dart';
import 'package:test/test.dart';

void main() {
  setUp(Logster.reset);

  group('LogLevel', () {
    test('orders severities monotonically and respects off sentinel', () {
      expect(LogLevel.trace.value, lessThan(LogLevel.debug.value));
      expect(LogLevel.debug.value, lessThan(LogLevel.info.value));
      expect(LogLevel.info.value, lessThan(LogLevel.warning.value));
      expect(LogLevel.warning.value, lessThan(LogLevel.error.value));
      expect(LogLevel.error.value, lessThan(LogLevel.fatal.value));

      expect(LogLevel.warning.isAtLeast(LogLevel.info), isTrue);
      expect(LogLevel.debug.isAtLeast(LogLevel.info), isFalse);
      expect(LogLevel.off.isAtLeast(LogLevel.trace), isFalse);
    });
  });

  group('Logster', () {
    test('routes records to named and child loggers with rootName prefix', () {
      final memory = MemoryLogSink();
      Logster.configure(rootName: 'Splity', sinks: <LogSink>[memory]);

      final net = Logster.named('Network');
      final auth = net.child('Auth');

      net.info('GET /rooms', fields: <String, Object?>{'status': 200});
      auth.warning('Token expiring soon');

      expect(memory.records, hasLength(2));
      expect(memory.records[0].loggerName, 'Splity:Network');
      expect(memory.records[0].fields['status'], 200);
      expect(memory.records[1].loggerName, 'Splity:Network.Auth');
      expect(memory.records[1].level, LogLevel.warning);
    });

    test('filters by minimum level and tags', () {
      final memory = MemoryLogSink();
      final logger = Logster.custom(
        sinks: <LogSink>[memory],
        filter: const CompositeFilter(<LogFilter>[
          LevelFilter(LogLevel.warning),
          TagFilter(
            allow: <String>{'Auth', 'Network'},
            deny: <String>{'Auth.Debug'},
          ),
        ]),
      );

      logger.info('ignored level', name: 'Auth');
      logger.warning('ignored tag', name: 'UI');
      logger.error('denied child', name: 'Auth.Debug');
      logger.warning('kept', name: 'Network.Client');

      expect(memory.records, hasLength(1));
      expect(memory.records.single.message, 'kept');
    });

    test('redacts sensitive fields recursively before delivering to sinks', () {
      final memory = MemoryLogSink();
      final logger = Logster.custom(
        sinks: <LogSink>[memory],
        redactors: <LogRedactor>[KeyRedactor()],
      );

      logger.info(
        'Login payload',
        fields: <String, Object?>{
          'email': 'dev@example.com',
          'password': 'secret-value',
          'headers': <String, Object?>{
            'Authorization': 'Bearer abc',
            'x-api-key': 'xyz',
            'content-type': 'application/json',
          },
          'items': <Object?>[
            <String, Object?>{'refresh_token': 'rt-123', 'id': 1},
          ],
        },
      );

      final fields = memory.records.single.fields;
      expect(fields['email'], 'dev@example.com');
      expect(fields['password'], '***');
      final headers = fields['headers']! as Map<String, Object?>;
      expect(headers['Authorization'], '***');
      expect(headers['x-api-key'], 'xyz');
      expect(headers['content-type'], 'application/json');
      final items = fields['items']! as List<Object?>;
      final firstItem = items.single! as Map<String, Object?>;
      expect(firstItem['refresh_token'], '***');
      expect(firstItem['id'], 1);
    });

    test('isolates sink exceptions via onSinkError', () {
      final capturedErrors = <Object>[];
      final healthy = MemoryLogSink();
      final failing = CallbackLogSink((_) => throw StateError('boom'));

      final logger = Logster.custom(
        sinks: <LogSink>[failing, healthy],
        onSinkError: (error, _) => capturedErrors.add(error),
      );

      logger.error('still delivered');

      expect(capturedErrors, hasLength(1));
      expect(capturedErrors.single, isA<StateError>());
      expect(healthy.records, hasLength(1));
      expect(healthy.records.single.message, 'still delivered');
    });

    test('measure logs sync and async durations and rethrows errors', () async {
      final memory = MemoryLogSink();
      final logger = Logster.custom(sinks: <LogSink>[memory]);

      final syncResult = logger.measure('sum', () => 2 + 2);
      expect(syncResult, 4);

      final asyncResult = await logger.measure('fetch', () async {
        await Future<void>.delayed(const Duration(milliseconds: 5));
        return 'ok';
      });
      expect(asyncResult, 'ok');

      await expectLater(
        () => logger.measure<void>('explode', () async {
          throw const FormatException('bad payload');
        }),
        throwsFormatException,
      );

      expect(memory.records, hasLength(3));
      expect(memory.records[0].fields['operation'], 'sum');
      expect(memory.records[0].fields['durationMs'], isA<int>());
      expect(memory.records[1].fields['operation'], 'fetch');
      expect(memory.records[2].level, LogLevel.error);
      expect(memory.records[2].error, isA<FormatException>());
    });

    test(
      'captures caller when includeCaller is true and skips ignored patterns',
      () {
        final memory = MemoryLogSink();
        final logger = Logster.custom(
          sinks: <LogSink>[memory],
          includeCaller: true,
          ignoredCallerPatterns: const <String>['fake_wrapper_marker'],
        );

        logger.debug('trace caller');

        expect(memory.records.single.caller, isNotNull);
        expect(memory.records.single.caller, contains('logster_test.dart'));

        final skipSelf = Logster.custom(
          sinks: <LogSink>[memory],
          includeCaller: true,
          ignoredCallerPatterns: const <String>['logster_test.dart'],
        );
        skipSelf.debug('skip caller');
        expect(
          memory.records.last.caller,
          isNot(contains('logster_test.dart')),
        );
      },
    );

    test('fatal always marks record fatal', () {
      final memory = MemoryLogSink();
      final logger = Logster.custom(sinks: <LogSink>[memory]);

      logger.fatal('unrecoverable');

      expect(memory.records.single.level, LogLevel.fatal);
      expect(memory.records.single.fatal, isTrue);
    });
  });

  group('Sinks & Formatters', () {
    test('MemoryLogSink evicts oldest entries past capacity', () {
      final memory = MemoryLogSink(capacity: 2);
      final logger = Logster.custom(sinks: <LogSink>[memory]);

      logger
        ..info('one')
        ..warning('two')
        ..error('three');

      expect(memory.records.map((record) => record.message).toList(), <String>[
        'two',
        'three',
      ]);
      expect(memory.whereLevel(LogLevel.error), hasLength(1));
      expect(memory.exportText(), contains('three'));
      memory.clear();
      expect(memory.records, isEmpty);
    });

    test('ConsoleLogSink writes formatted lines to output callback', () {
      final lines = <String>[];
      final console = ConsoleLogSink(
        formatter: const CompactLogFormatter(includeTimestamp: false),
        output: lines.add,
      );
      final logger = Logster.custom(sinks: <LogSink>[console]);

      logger.warning('slow query', fields: <String, Object?>{'ms': 320});

      expect(lines.single, '[W] [App] slow query ms=320');
    });

    test('PrettyLogFormatter and JsonLogFormatter render cleanly', () {
      final record = LogRecord(
        timestamp: DateTime.utc(2026, 12, 19, 12),
        level: LogLevel.error,
        loggerName: 'Sync',
        message: 'Failed',
        fields: <String, Object?>{
          'retry': 2,
          'duration': const Duration(seconds: 3),
        },
        error: StateError('offline'),
        sequenceNumber: 7,
      );

      final pretty = const PrettyLogFormatter().format(record);
      expect(pretty, contains('[ERROR] [Sync] Failed'));
      expect(pretty, contains('retry=2'));

      final jsonLine = const JsonLogFormatter().format(record);
      final decoded = jsonDecode(jsonLine) as Map<String, Object?>;
      expect(decoded['level'], 'ERROR');
      expect(decoded['logger'], 'Sync');
      expect(decoded['seq'], 7);
      final fields = decoded['fields']! as Map<String, Object?>;
      expect(fields['duration'], 3000);
    });

    test('FilteredLogSink and MultiLogSink compose cleanly', () async {
      final errorsOnly = MemoryLogSink();
      final all = MemoryLogSink();
      var flushed = false;
      var closed = false;

      final sink = MultiLogSink(<LogSink>[
        all,
        FilteredLogSink(
          sink: errorsOnly,
          filter: const LevelFilter(LogLevel.error),
        ),
        CallbackLogSink(
          (_) {},
          onFlush: () => flushed = true,
          onClose: () => closed = true,
        ),
      ]);

      final logger = Logster.custom(sinks: <LogSink>[sink]);
      logger
        ..info('ok')
        ..error('bad');

      await logger.flush();
      await logger.close();

      expect(all.records, hasLength(2));
      expect(errorsOnly.records, hasLength(1));
      expect(flushed, isTrue);
      expect(closed, isTrue);
    });
  });

  group('Extensions', () {
    test('logs and logAs return the receiver and normalize Set/Map labels', () {
      final memory = MemoryLogSink();
      Logster.configure(sinks: <LogSink>[memory]);

      final numValue = 42.logs;
      expect(numValue, 42);
      final setValue = <Object>{'a', true}.logs;
      expect(setValue, hasLength(2));
      final mapValue = <Object, Object>{1: 'one'}.logAs('Lookup');
      expect(mapValue[1], 'one');
      String? nullable;
      expect(nullable.logs, isNull);

      expect(memory.records[0].loggerName, 'int');
      expect(memory.records[1].loggerName, 'Set');
      expect(memory.records[2].loggerName, 'Lookup');
      expect(memory.records[3].loggerName, 'Null');
    });
  });
}
