import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'screens/login_screen.dart';
import 'screens/app_state.dart';
import 'screens/home_tab.dart';
import 'providers/theme_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initNotifications(); // initialise local notifications on startup
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeManager()),
        ChangeNotifierProvider(create: (_) => AppState()),
      ],
      child: const NutrigenApp(),
    ),
  );
}

class NutrigenApp extends StatelessWidget {
  const NutrigenApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeManager = Provider.of<ThemeManager>(context);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Nutrigen',

      // --- LIGHT THEME ---
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        primaryColor: const Color(0xFF4F772D),
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),
        cardColor: Colors.white,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4F772D),
          brightness: Brightness.light,
        ),
      ),

      // --- DARK THEME ---
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        primaryColor: const Color(0xFF90A955),
        scaffoldBackgroundColor: const Color(0xFF121212),
        cardColor: const Color(0xFF1E1E1E),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4F772D),
          brightness: Brightness.dark,
        ),
      ),

      themeMode: themeManager.themeMode,
      home: const LoginScreen(),
    );
  }
}