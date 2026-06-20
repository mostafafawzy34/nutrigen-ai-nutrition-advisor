import 'package:shared_preferences/shared_preferences.dart';

/// Saves all user profile and AI result fields to SharedPreferences.
/// Called after login AND after profile update so data is always fresh.
/// This is the single source of truth for local user data.
Future<void> saveUserToPrefs(
    SharedPreferences prefs, Map<String, dynamic> user) async {
  // ── Auth basics ────────────────────────────────────────────────────────────
  if (user['_id']      != null) await prefs.setString('userId',    user['_id']);
  if (user['fullName'] != null) await prefs.setString('userName',  user['fullName']);
  if (user['email']    != null) await prefs.setString('userEmail', user['email']);

  // ── Body metrics ───────────────────────────────────────────────────────────
  if (user['age']    != null) await prefs.setDouble('age',    (user['age']    as num).toDouble());
  if (user['weight'] != null) await prefs.setDouble('weight', (user['weight'] as num).toDouble());
  if (user['height'] != null) await prefs.setDouble('height', (user['height'] as num).toDouble());
  if (user['gender'] != null) await prefs.setString('gender', user['gender']);

  // ── Activity & goal ────────────────────────────────────────────────────────
  if (user['activityLevel'] != null) await prefs.setString('activityLevel', user['activityLevel']);
  if (user['fitnessGoal']   != null) await prefs.setString('fitnessGoal',   user['fitnessGoal']);

  // ── Disease IDs ───────────────────────────────────────────────────────────
  if (user['diseaseIds'] != null) {
    await prefs.setStringList(
        'diseaseIds', List<String>.from(user['diseaseIds']));
  }

  // ── AI results (bmi, body fat, macros etc.) ───────────────────────────────
  if (user['bmi']          != null) await prefs.setDouble('bmi',          (user['bmi']          as num).toDouble());
  if (user['bmiCategory']  != null) await prefs.setString('bmiCategory',  user['bmiCategory']);
  if (user['bodyFatPct']   != null) await prefs.setDouble('bodyFatPct',   (user['bodyFatPct']   as num).toDouble());
  if (user['leanMassKg']   != null) await prefs.setDouble('leanMassKg',   (user['leanMassKg']   as num).toDouble());
  if (user['fatMassKg']    != null) await prefs.setDouble('fatMassKg',    (user['fatMassKg']    as num).toDouble());
  if (user['bmr']          != null) await prefs.setDouble('bmr',          (user['bmr']          as num).toDouble());
  if (user['tdee']         != null) await prefs.setDouble('tdee',         (user['tdee']         as num).toDouble());
  if (user['dailyCalories']!= null) await prefs.setDouble('dailyCalories',(user['dailyCalories'] as num).toDouble());

  // ── Macros ─────────────────────────────────────────────────────────────────
  final macros = user['macros'] as Map<String, dynamic>?;
  if (macros != null) {
    if (macros['protein_g']       != null) await prefs.setDouble('proteinTarget', (macros['protein_g']       as num).toDouble());
    if (macros['carbohydrates_g'] != null) await prefs.setDouble('carbsTarget',   (macros['carbohydrates_g'] as num).toDouble());
    if (macros['fats_g']          != null) await prefs.setDouble('fatTarget',      (macros['fats_g']          as num).toDouble());
  }
}