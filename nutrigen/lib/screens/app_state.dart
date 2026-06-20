// import 'package:flutter/material.dart';

// /// Shared application state using ChangeNotifier.
// /// Holds today's intake totals so Home and Progress tabs
// /// update automatically when the user checks food in the Meals tab.
// class AppState extends ChangeNotifier {
//   double _caloriesEaten = 0;
//   double _proteinEaten  = 0;
//   double _carbsEaten    = 0;
//   double _fatEaten      = 0;

//   double get caloriesEaten => _caloriesEaten;
//   double get proteinEaten  => _proteinEaten;
//   double get carbsEaten    => _carbsEaten;
//   double get fatEaten      => _fatEaten;

//   /// Called by MealsTab every time a food is checked/unchecked.
//   void updateIntake({
//     required double calories,
//     required double protein,
//     required double carbs,
//     required double fat,
//   }) {
//     _caloriesEaten = calories;
//     _proteinEaten  = protein;
//     _carbsEaten    = carbs;
//     _fatEaten      = fat;
//     notifyListeners(); // triggers rebuild in HomeTab and ProgressTab
//   }

//   /// Reset to zero — called after profile edit or new day.
//   void resetIntake() {
//     _caloriesEaten = 0;
//     _proteinEaten  = 0;
//     _carbsEaten    = 0;
//     _fatEaten      = 0;
//     notifyListeners();
//   }
// }




import 'package:flutter/material.dart';

/// Shared application state — holds today's intake AND a reload signal.
/// Any tab can call triggerReload() and every listening tab will
/// re-fetch its server data automatically.
class AppState extends ChangeNotifier {
  // ── Intake totals ──────────────────────────────────────────────────────────
  double _caloriesEaten = 0;
  double _proteinEaten  = 0;
  double _carbsEaten    = 0;
  double _fatEaten      = 0;

  double get caloriesEaten => _caloriesEaten;
  double get proteinEaten  => _proteinEaten;
  double get carbsEaten    => _carbsEaten;
  double get fatEaten      => _fatEaten;

  /// Called by MealsTab every time a food is checked/unchecked.
  void updateIntake({
    required double calories,
    required double protein,
    required double carbs,
    required double fat,
  }) {
    _caloriesEaten = calories;
    _proteinEaten  = protein;
    _carbsEaten    = carbs;
    _fatEaten      = fat;
    notifyListeners();
  }

  /// Reset to zero — called after profile edit or new day.
  void resetIntake() {
    _caloriesEaten = 0;
    _proteinEaten  = 0;
    _carbsEaten    = 0;
    _fatEaten      = 0;
    notifyListeners();
  }

  // ── Reload signal ──────────────────────────────────────────────────────────
  // Each time a tab makes a change that other tabs should reflect,
  // it calls triggerReload(). Tabs that watch AppState via
  // context.watch<AppState>() and listen to reloadCount will
  // call their own _loadAll() when reloadCount changes.
  int _reloadCount = 0;
  int get reloadCount => _reloadCount;

  /// Call this after any action that should refresh other tabs:
  /// - Food checked/unchecked in MealsTab
  /// - Daily follow-up saved in HomeTab
  /// - Plan generated/swapped in MealsTab
  /// - Profile updated in ProfileTab
  void triggerReload() {
    _reloadCount++;
    notifyListeners();
  }

  // ── Plan change signal ─────────────────────────────────────────────────────
  // Separate counter so progress/home know specifically that
  // the meal plan changed and must re-read cachedMealPlan.
  int _planVersion = 0;
  int get planVersion => _planVersion;

  void triggerPlanChange() {
    _planVersion++;
    _reloadCount++;
    notifyListeners();
  }

  // ── Vitals change signal ───────────────────────────────────────────────────
  // Bumped when DailyFollowUpSheet saves — home & progress reload vitals.
  int _vitalsVersion = 0;
  int get vitalsVersion => _vitalsVersion;

  void triggerVitalsChange() {
    _vitalsVersion++;
    _reloadCount++;
    notifyListeners();
  }
}