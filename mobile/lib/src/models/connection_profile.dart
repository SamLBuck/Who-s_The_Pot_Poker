import '../network/transport_policy.dart';

enum ConnectionDiagnosticKind {
  connected,
  invalidInput,
  unreachable,
  incompatible,
  disconnected,
}

class ConnectionDiagnostic {
  const ConnectionDiagnostic({
    required this.kind,
    required this.message,
    required this.retryAllowed,
    required this.changeAddressRecommended,
  });

  final ConnectionDiagnosticKind kind;
  final String message;
  final bool retryAllowed;
  final bool changeAddressRecommended;

  bool get isConnected => kind == ConnectionDiagnosticKind.connected;
}

class ConnectionProfile {
  const ConnectionProfile._({
    required this.origin,
    required this.websocketEndpoint,
    this.lastValidatedAt,
  });

  factory ConnectionProfile.parse(
    String input, {
    required TransportPolicy policy,
    DateTime? lastValidatedAt,
  }) {
    final trimmed = input.trim();
    final uri = Uri.tryParse(trimmed);
    if (trimmed.isEmpty || uri == null || !uri.hasAuthority) {
      throw const FormatException(
        'Enter a complete address such as http://192.168.1.50:8081.',
      );
    }
    final scheme = uri.scheme.toLowerCase();
    if ((scheme != 'http' && scheme != 'https') || uri.host.isEmpty) {
      throw const FormatException(
          'The backend address must use HTTP or HTTPS.');
    }
    if (uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        (uri.path.isNotEmpty && uri.path != '/')) {
      throw const FormatException(
        'Enter only the backend origin, without credentials, paths, or query text.',
      );
    }
    if (uri.hasPort && (uri.port < 1 || uri.port > 65535)) {
      throw const FormatException(
        'The backend port must be between 1 and 65535.',
      );
    }
    if (!policy.allows(uri)) {
      throw const FormatException(
        'This build requires a secure HTTPS backend address.',
      );
    }

    final normalized = uri.replace(
      scheme: scheme,
      host: uri.host.toLowerCase(),
      path: '',
      query: null,
      fragment: null,
    );
    final canonical = normalized.toString().replaceFirst(RegExp(r'/$'), '');
    final socket = normalized.replace(
      scheme: scheme == 'https' ? 'wss' : 'ws',
      path: '/ws',
    );
    return ConnectionProfile._(
      origin: canonical,
      websocketEndpoint: socket.toString(),
      lastValidatedAt: lastValidatedAt,
    );
  }

  final String origin;
  final String websocketEndpoint;
  final DateTime? lastValidatedAt;

  static bool inputUsesLoopback(String input) {
    final uri = Uri.tryParse(input.trim());
    return uri != null && uri.hasAuthority && isLoopbackHost(uri.host);
  }

  static bool isLoopbackHost(String host) {
    final normalized = host.toLowerCase();
    return normalized == 'localhost' ||
        normalized == '::1' ||
        _isIpv4Loopback(normalized);
  }

  static bool _isIpv4Loopback(String host) {
    final octets = host.split('.');
    if (octets.length != 4) {
      return false;
    }
    final values = octets.map(int.tryParse).toList();
    return values
            .every((value) => value != null && value >= 0 && value <= 255) &&
        values.first == 127;
  }

  bool get isLoopback {
    return isLoopbackHost(Uri.parse(origin).host);
  }

  String? get loopbackGuidance => isLoopback
      ? 'Loopback points to this physical device. Use the backend computer\'s local-network address instead.'
      : null;

  ConnectionProfile validatedAt(DateTime value) => ConnectionProfile._(
        origin: origin,
        websocketEndpoint: websocketEndpoint,
        lastValidatedAt: value,
      );
}
