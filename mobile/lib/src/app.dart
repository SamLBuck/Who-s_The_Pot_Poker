import 'package:flutter/material.dart';

import 'features/home/home_screen.dart';

class WhosThePotApp extends StatelessWidget {
  const WhosThePotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Who's the Pot",
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF167A5B)),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
