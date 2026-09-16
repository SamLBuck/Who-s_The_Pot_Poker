import 'package:flutter_test/flutter_test.dart';
import 'package:whos_the_pot/src/network/transport_policy.dart';

void main() {
  test('debug policy permits http and https', () {
    const policy = TransportPolicy(allowDevelopmentCleartext: true);
    expect(policy.allows(Uri.parse('http://192.168.1.2:8081')), isTrue);
    expect(policy.allows(Uri.parse('https://poker.example')), isTrue);
  });

  test('secure policy permits only https', () {
    const policy = TransportPolicy.secure();
    expect(policy.allows(Uri.parse('http://192.168.1.2:8081')), isFalse);
    expect(policy.allows(Uri.parse('https://poker.example')), isTrue);
  });
}
