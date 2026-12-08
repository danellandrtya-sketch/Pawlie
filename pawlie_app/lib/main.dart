import 'package:flutter/material.dart';
import 'core/app_theme.dart';
import 'screens/onboarding/onboarding_screen.dart';

void main() {
  runApp(const PawlieApp());
}

class PawlieApp extends StatelessWidget {
  const PawlieApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pawlie App',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const OnboardingScreen(),
    );
  }
}