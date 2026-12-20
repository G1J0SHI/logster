# Logster

![publisher][publisher]
![version][version]
![likes][likes]
![points][points]
![downloads][downloads]

Lightweight, zero-dependency structured logger for Dart and Flutter.

## Install

```sh
dart pub add logster
```

## Usage

```dart
import 'package:logster/logster.dart';

Logster.configure(
  rootName: 'MyApp',
  minLevel: LogLevel.debug,
  redactors: [KeyRedactor()],
  sinks: [const DeveloperLogSink(), const ConsoleLogSink()],
);

final log = Logster.named('Auth');
log.info('Signed in', fields: {'userId': 'u_42', 'token': 'secret'});
final profile = await log.measure('load_profile', fetchProfile);

final sum = [10, 20].logs.reduce((a, b) => a + b);
sum.logAs('Total', level: LogLevel.info);
```

[publisher]: https://img.shields.io/pub/publisher/logster
[version]: https://img.shields.io/pub/v/logster
[likes]: https://img.shields.io/pub/likes/logster
[points]: https://img.shields.io/pub/points/logster
[downloads]: https://img.shields.io/pub/dm/logster
