import 'package:flutter/material.dart';
import 'screens/login/login_screen.dart';

void main() => runApp(const IaEtiquetasApp());

class IaEtiquetasApp extends StatelessWidget {
  const IaEtiquetasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'IA Etiquetas',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const LoginScreen(),
    );
  }
}