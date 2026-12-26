import 'package:flutter/material.dart';
import 'screens/caja_fuerte_screen.dart';

void main() {
  runApp(const CajaFuerteApp());
}

class CajaFuerteApp extends StatelessWidget {
  const CajaFuerteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Caja Fuerte',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
        ),
        useMaterial3: true,
      ),
      home: const CajaFuerteScreen(),
    );
  }
}