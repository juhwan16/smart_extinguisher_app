// lib/main.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_extinguisher_app/login_screen.dart';
import 'package:smart_extinguisher_app/screens/main_navigator.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  Widget? _initialScreen;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkLoginStatus();
  }

  Future<void> _checkLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');

    if (token != null && token.isNotEmpty) {
      _initialScreen = const MainNavigator();
    } else {
      _initialScreen = const LoginScreen();
    }

    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF0A84FF);
    const primaryContainer = Color(0xFFD9EEFF);
    const surface = Colors.white;
    const background = Color(0xFFF6F7FB);
    const accent = Color(0xFF34C759);

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        secondary: accent,
        background: background,
        surface: surface,
      ),
    );

    if (_isLoading) {
      return MaterialApp(
        home: Scaffold(
          body: Center(child: CircularProgressIndicator(color: primary)),
        ),
      );
    }

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: '소화기 관리 앱',
      theme: base.copyWith(
        scaffoldBackgroundColor: background,
        appBarTheme: base.appBarTheme.copyWith(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0.5,
          centerTitle: true,
        ),
        cardTheme: base.cardTheme.copyWith(
          color: surface,
          elevation: 6,
          shadowColor: Colors.black.withOpacity(0.06),
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: Colors.white,
            elevation: 2,
            minimumSize: const Size(double.infinity, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.grey[100],
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: primary, width: 1.5),
          ),
        ),
      ),
      home: _initialScreen!,
    );
  }
}
