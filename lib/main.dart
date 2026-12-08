import 'package:flutter/material.dart';

import 'ui/screens/truth_table_screen.dart';

void main() {
  runApp(const DiscreteMathApp());
}

/// Root widget: sets up theming and the home screen.
class DiscreteMathApp extends StatelessWidget {
  const DiscreteMathApp({super.key});

  static const _seed = Colors.indigo;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Discrete Math Solver',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: _seed),
      darkTheme: ThemeData(colorSchemeSeed: _seed, brightness: Brightness.dark),
      home: const TruthTableScreen(),
    );
  }
}
