
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'home_tab.dart';
import 'meals_tab.dart';
import 'chatbot_tab.dart';
import 'progress_tab.dart';
import 'profile_tab.dart';
import 'app_state.dart';

class MainScaffold extends StatefulWidget {
  const MainScaffold({super.key});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  int _currentIndex    = 0;
  int _mealsTabVersion = 0; // bumped on profile edit to force MealsTab rebuild

  void _navigateToHome()    => setState(() => _currentIndex = 0);
  void _navigateToMeals()   => setState(() => _currentIndex = 1);
  void _navigateToProfile() => setState(() => _currentIndex = 4);

  // Called when profile is saved — wipes meal plan cache and rebuilds MealsTab
  void _onProfileEdited() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('cachedMealPlan');
    await prefs.remove('cachedMealPlanDate');

    // Reset shared intake state so home/progress show 0
    if (mounted) {
      context.read<AppState>().resetIntake();
      context.read<AppState>().triggerPlanChange();
      setState(() {
        _mealsTabVersion++;
        _currentIndex = 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final List<Widget> pages = [
      HomeTab(
        onProfileClick: _navigateToProfile,
        onViewMealPlan: _navigateToMeals,
      ),
      MealsTab(
        key: ValueKey('meals_$_mealsTabVersion'),
        onBackToHome: _navigateToHome,
      ),
      const ProgressTab(),
      ChatbotTab(onBackToHome: _navigateToHome),
      ProfileTab(
        onBackToHome: _navigateToHome,
        onProfileEdited: _onProfileEdited,
      ),
    ];

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: IndexedStack(index: _currentIndex, children: pages),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        backgroundColor:     isDark ? const Color(0xFF1E1E1E) : Colors.white,
        selectedItemColor:   isDark ? const Color(0xFF90A955) : Colors.black,
        unselectedItemColor: isDark ? Colors.white38 : Colors.grey,
        selectedLabelStyle:  const TextStyle(fontWeight: FontWeight.bold),
        elevation: 10,
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(
              icon: Icon(Icons.restaurant_menu_outlined),
              activeIcon: Icon(Icons.restaurant_menu), label: 'Meals'),
          BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart_outlined),
              activeIcon: Icon(Icons.bar_chart), label: 'Progress'),
          BottomNavigationBarItem(
              icon: Icon(Icons.smart_toy_outlined),
              activeIcon: Icon(Icons.smart_toy), label: 'Chatbot'),
          BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}
