import 'package:flutter/material.dart';

import '../features/auth/auth_gate.dart';

class SysMecApp extends StatelessWidget {
  const SysMecApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SysMec',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      darkTheme: ThemeData(
          colorSchemeSeed: Colors.indigo,
          brightness: Brightness.dark,
          useMaterial3: true),
      home: const AuthGate(),
    );
  }
}
