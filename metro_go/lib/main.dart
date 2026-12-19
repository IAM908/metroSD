import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'home_screen.dart';
import 'onboarding_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );
  final prefs = await SharedPreferences.getInstance();
  final hasSeenOnboarding = prefs.getBool('has_seen_onboarding') ?? false;

  runApp(MetroGoApp(showOnboarding: !hasSeenOnboarding));
}

class MetroGoApp extends StatelessWidget {
  final bool showOnboarding;

  const MetroGoApp({super.key, required this.showOnboarding});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light().copyWith(
        scaffoldBackgroundColor: const Color(0xFFF4F6FA),
        colorScheme: const ColorScheme.light(
          primary: Color(0xFF157A3E),
          secondary: Color(0xFF1E3272),
          error: Color(0xFFD6232D),
          surface: Color(0xFFFFFFFF),
        ),
      ),
      home: showOnboarding ? const _OnboardingWrapper() : const HomeScreen(),
    );
  }
}

class _OnboardingWrapper extends StatelessWidget {
  const _OnboardingWrapper();

  @override
  Widget build(BuildContext context) {
    return OnboardingScreen(
      onFinished: () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      },
    );
  }
}