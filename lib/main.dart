// lib/main.dart
import 'package:flutter/material.dart';
import 'parallax/presentation/sensors_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: SensorsScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
