import 'package:flutter/material.dart';

import 'home_screen.dart';

void main() {
  runApp(const MatterApp());
}

class MatterApp extends StatelessWidget {
  const MatterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Matter Controller',
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
