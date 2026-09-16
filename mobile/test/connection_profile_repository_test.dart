import 'package:flutter_test/flutter_test.dart';
import 'package:whos_the_pot/src/models/connection_profile.dart';
import 'package:whos_the_pot/src/network/connection_profile_repository.dart';
import 'package:whos_the_pot/src/network/transport_policy.dart';

void main() {
  const policy = TransportPolicy(allowDevelopmentCleartext: true);

  test('save, load, replace, and reset last successful profile', () async {
    final repository = ConnectionProfileRepository.inMemory();
    final first = ConnectionProfile.parse(
      'http://192.168.1.10:8081',
      policy: policy,
    );
    final second = ConnectionProfile.parse(
      'http://192.168.1.11:8081',
      policy: policy,
    );

    expect(await repository.load(policy: policy), isNull);
    await repository.saveSuccessful(first);
    expect((await repository.load(policy: policy))?.origin, first.origin);
    await repository.saveSuccessful(second);
    expect((await repository.load(policy: policy))?.origin, second.origin);
    await repository.reset();
    expect(await repository.load(policy: policy), isNull);
  });
}
