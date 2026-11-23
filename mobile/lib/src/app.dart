import 'package:flutter/material.dart';

import 'features/connection/connection_setup_screen.dart';
import 'features/home/home_screen.dart';
import 'network/connection_service.dart';

class WhosThePotApp extends StatefulWidget {
  const WhosThePotApp({super.key, this.connectionService});

  final ConnectionService? connectionService;

  @override
  State<WhosThePotApp> createState() => _WhosThePotAppState();
}

class _WhosThePotAppState extends State<WhosThePotApp> {
  late final ConnectionService _connectionService =
      widget.connectionService ?? ConnectionService();
  late Future<void> _initialization = _connectionService.initialize();

  void _refresh() {
    setState(() {
      _initialization = Future<void>.value();
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Who's the Pot",
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF167A5B)),
        useMaterial3: true,
      ),
      home: FutureBuilder<void>(
        future: _initialization,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Scaffold(
              body: SafeArea(child: Center(child: CircularProgressIndicator())),
            );
          }
          if (!_connectionService.isConfigured) {
            return ConnectionSetupScreen(
              connectionSession: _connectionService,
              onConnected: _refresh,
            );
          }
          return HomeScreen(connectionSession: _connectionService);
        },
      ),
    );
  }
}
