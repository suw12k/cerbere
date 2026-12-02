import 'package:flutter/material.dart';

import 'screens/home_screen.dart';

void main() {
  runApp(const CerbereApp());
}

class CerbereApp extends StatelessWidget {
  const CerbereApp({super.key});

  // Couleurs de Cerbère : noir et rouge "Enfers".
  static const Color rouge = Color(0xFFC62828);
  static const Color fond = Color(0xFF0E0E10);
  static const Color carte = Color(0xFF1A1A1E);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cerbère',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: fond,
        colorScheme: ColorScheme.fromSeed(
          seedColor: rouge,
          brightness: Brightness.dark,
          primary: rouge,
          surface: carte,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: fond,
          centerTitle: true,
          elevation: 0,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
