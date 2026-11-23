import 'package:flutter_test/flutter_test.dart';
import 'package:whos_the_pot/src/models/connection_profile.dart';
import 'package:whos_the_pot/src/network/transport_policy.dart';

void main() {
  group('ConnectionProfile', () {
    test('normalizes a root origin and derives websocket endpoint', () {
      final profile = ConnectionProfile.parse(
        ' HTTP://192.168.1.50:8081/ ',
        policy: const TransportPolicy(allowDevelopmentCleartext: true),
      );

      expect(profile.origin, 'http://192.168.1.50:8081');
      expect(profile.websocketEndpoint, 'ws://192.168.1.50:8081/ws');
    });

    test('derives secure websocket endpoint', () {
      final profile = ConnectionProfile.parse(
        'https://poker.example.test',
        policy: const TransportPolicy.secure(),
      );

      expect(profile.websocketEndpoint, 'wss://poker.example.test/ws');
    });

    test('accepts the valid explicit port boundaries', () {
      for (final port in <int>[1, 65535]) {
        final profile = ConnectionProfile.parse(
          'https://poker.example.test:$port',
          policy: const TransportPolicy.secure(),
        );

        expect(profile.origin, 'https://poker.example.test:$port');
        expect(
          profile.websocketEndpoint,
          'wss://poker.example.test:$port/ws',
        );
      }
    });

    for (final invalid in <String>[
      '',
      '192.168.1.50:8081',
      'ftp://192.168.1.50',
      'http://user:pass@192.168.1.50',
      'http://192.168.1.50/api',
      'http://192.168.1.50?query=yes',
      'http://192.168.1.50#fragment',
      'http://192.168.1.50:0',
      'http://192.168.1.50:65536',
    ]) {
      test('rejects invalid origin "$invalid"', () {
        expect(
          () => ConnectionProfile.parse(
            invalid,
            policy: const TransportPolicy(allowDevelopmentCleartext: true),
          ),
          throwsFormatException,
        );
      });
    }

    test('secure policy rejects cleartext before network I/O', () {
      expect(
        () => ConnectionProfile.parse(
          'http://192.168.1.50:8081',
          policy: const TransportPolicy.secure(),
        ),
        throwsFormatException,
      );
    });

    test('loopback guidance identifies physical-device trap', () {
      final profile = ConnectionProfile.parse(
        'http://localhost:8081',
        policy: const TransportPolicy(allowDevelopmentCleartext: true),
      );

      expect(profile.isLoopback, isTrue);
      expect(profile.loopbackGuidance, contains('physical device'));
    });
  });
}
