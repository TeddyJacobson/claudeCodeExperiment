import 'package:flutter/material.dart';

import 'ui/screens/truth_table_screen.dart';
import 'ui/theme/app_theme.dart';

void main() {
  runApp(const DiscreteMathApp());
}

/// Root widget: sets up theming and the home screen.
class DiscreteMathApp extends StatelessWidget {
  const DiscreteMathApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Discrete Math Solver',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: const TruthTableScreen(),
    );
  }
}
