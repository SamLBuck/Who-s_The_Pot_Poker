import 'package:flutter/foundation.dart';

class TransportPolicy {
  const TransportPolicy({required this.allowDevelopmentCleartext});

  const TransportPolicy.secure() : allowDevelopmentCleartext = false;

  factory TransportPolicy.forCurrentBuild() =>
      TransportPolicy(allowDevelopmentCleartext: kDebugMode);

  final bool allowDevelopmentCleartext;

  bool allows(Uri origin) {
    if (origin.scheme == 'https') {
      return true;
    }
    return allowDevelopmentCleartext && origin.scheme == 'http';
  }

  bool allowsSocket(Uri endpoint) {
    if (endpoint.scheme == 'wss') {
      return true;
    }
    return allowDevelopmentCleartext && endpoint.scheme == 'ws';
  }
}
