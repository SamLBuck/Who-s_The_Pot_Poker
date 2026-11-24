import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String readTracked(String path) => File(path).readAsStringSync();

void main() {
  group('tracked release transport configuration', () {
    test('Android keeps cleartext support in Debug only', () {
      final main = readTracked('android/app/src/main/AndroidManifest.xml');
      final debug = readTracked('android/app/src/debug/AndroidManifest.xml');

      expect(main, contains('android.permission.INTERNET'));
      expect(main, contains('android:usesCleartextTraffic="false"'));
      expect(main, isNot(contains('android:networkSecurityConfig')));
      expect(debug, contains('android:usesCleartextTraffic="true"'));
      expect(
        debug,
        contains(
            'android:networkSecurityConfig="@xml/network_security_config"'),
      );
    });

    test('Apple keeps the ATS exception in the Debug plist only', () {
      final release = readTracked('ios/Runner/Info.plist');
      final debug = readTracked('ios/Runner/Info-Debug.plist');

      expect(release, isNot(contains('NSAppTransportSecurity')));
      expect(release, isNot(contains('NSAllowsArbitraryLoads')));
      expect(debug, contains('NSAppTransportSecurity'));
      expect(debug, contains('NSAllowsArbitraryLoads'));
      expect(release, contains('NSLocalNetworkUsageDescription'));
      expect(debug, contains('NSLocalNetworkUsageDescription'));
    });

    test('Xcode assigns the Debug plist only to Debug', () {
      final project = readTracked('ios/Runner.xcodeproj/project.pbxproj');

      expect(
        RegExp(r'INFOPLIST_FILE = "Runner/Info-Debug\.plist";')
            .allMatches(project),
        hasLength(1),
      );
      expect(
        RegExp(r'INFOPLIST_FILE = Runner/Info\.plist;').allMatches(project),
        hasLength(2),
      );
    });
  });
}
