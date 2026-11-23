import 'package:flutter/material.dart';
import '../../network/connection_service.dart';
import '../home/home_screen.dart';
import 'connection_setup_screen.dart';

class DisconnectedBanner extends StatelessWidget {
  const DisconnectedBanner({super.key, this.connectionSession});
  final ConnectionSession? connectionSession;
  @override
  Widget build(BuildContext context) => Card(
      child: Padding(
          padding: const EdgeInsets.all(12),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text(
                'Disconnected. Showing the last received state. Actions are paused. Check your network and open connection settings. Automatic reconnection is not available.'),
            if (connectionSession != null)
              TextButton(
                  onPressed: () {
                    Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (setupContext) => ConnectionSetupScreen(
                            connectionSession: connectionSession!,
                            allowBack: true,
                            onConnected: () {
                              Navigator.of(setupContext).pushAndRemoveUntil(
                                  MaterialPageRoute<void>(
                                      builder: (_) => HomeScreen(
                                          connectionSession:
                                              connectionSession!)),
                                  (_) => false);
                            })));
                  },
                  child: const Text('Connection settings')),
          ])));
}
