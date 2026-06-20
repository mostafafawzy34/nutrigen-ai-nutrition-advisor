// import 'package:flutter/material.dart';
// import 'package:provider/provider.dart';
// import 'app_state.dart';
// import 'package:http/http.dart' as http;
// import 'package:shared_preferences/shared_preferences.dart';
// import 'dart:convert';
// import '../config.dart';

// class ProgressTab extends StatefulWidget {
//   const ProgressTab({super.key});

//   @override
//   State<ProgressTab> createState() => _ProgressTabState();
// }

// class _ProgressTabState extends State<ProgressTab> {
//   bool _isLoading = true;

//   // ── Profile ────────────────────────────────────────────────────────────────
//   double _bmi          = 0;
//   String _bmiCategory  = '';
//   double _bodyFatPct   = 0;
//   double _weight       = 0;
//   double _height       = 0;
//   double _leanMassKg   = 0;
//   String _fitnessGoal  = '';

//   // ── Today's plan targets ───────────────────────────────────────────────────
//   double _dailyCalTarget = 0;
//   double _proteinTarget  = 0;
//   double _carbsTarget    = 0;
//   double _fatTarget      = 0;

//   // ── Vitals ─────────────────────────────────────────────────────────────────
//   double _sleepHours  = 0;
//   double _waterLiters = 0;

//   // ── Weekly history ─────────────────────────────────────────────────────────
//   List<_DayData> _weekDays = [];

//   // ── Weekly lifestyle averages ─────────────────────────────────────────
//   double _avgSleep  = 0;
//   double _avgWater  = 0;
//   double _avgStress = 0;
//   double _avgEffort = 0;

//   @override
//   void initState() {
//     super.initState();
//     _loadAll();
//   }

//   // ── Today's score computed live from AppState + plan targets ──────────────
//   // This updates instantly when food is checked without a server round-trip
//   int _todayScore(AppState appState) {
//     if (_dailyCalTarget <= 0) return 0;
//     final calScore  = _dailyCalTarget  > 0 ? (appState.caloriesEaten / _dailyCalTarget).clamp(0.0, 1.0)  * 40 : 0.0;
//     final protScore = _proteinTarget   > 0 ? (appState.proteinEaten  / _proteinTarget).clamp(0.0, 1.0)   * 20 : 0.0;
//     final carbScore = _carbsTarget     > 0 ? (appState.carbsEaten    / _carbsTarget).clamp(0.0, 1.0)     * 20 : 0.0;
//     final fatScore  = _fatTarget       > 0 ? (appState.fatEaten      / _fatTarget).clamp(0.0, 1.0)       * 20 : 0.0;
//     return (calScore + protScore + carbScore + fatScore).round();
//   }

//   // ── Weekly avg computed live: past days from server + today from AppState ──
//   double _weeklyAvgLive(AppState appState) {
//     final todayStr = _todayStrLocal();
//     int total = 0;
//     int count = 0;

//     for (final day in _weekDays) {
//       if (day.date == todayStr) {
//         // Today: use live AppState score
//         if (_dailyCalTarget > 0) {
//           total += _todayScore(appState);
//           count++;
//         }
//       } else if (day.score != null) {
//         total += day.score!;
//         count++;
//       }
//     }

//     if (count == 0) return 0;
//     return total / count;
//   }

//   String _todayStrLocal() {
//     final n = DateTime.now();
//     return '${n.year}-${n.month.toString().padLeft(2, "0")}-${n.day.toString().padLeft(2, "0")}';
//   }

//   Future<void> _loadAll() async {
//     setState(() => _isLoading = true);

//     final prefs  = await SharedPreferences.getInstance();
//     final userId = prefs.getString('userId') ?? '';

//     // Profile
//     _bmi         = prefs.getDouble('bmi')         ?? 0;
//     _bmiCategory = prefs.getString('bmiCategory') ?? '';
//     _bodyFatPct  = prefs.getDouble('bodyFatPct')  ?? 0;
//     _weight      = prefs.getDouble('weight')      ?? 0;
//     _height      = prefs.getDouble('height')      ?? 0;
//     _leanMassKg  = prefs.getDouble('leanMassKg')  ?? 0;

//     const goalLabels = {
//       'lose_weight': 'Lose Weight', 'maintain_weight': 'Maintain Weight',
//       'gain_weight': 'Gain Weight', 'build_muscle': 'Build Muscle',
//     };
//     _fitnessGoal = goalLabels[prefs.getString('fitnessGoal') ?? ''] ?? '';

//     // Plan targets from cache
//     final cached   = prefs.getString('cachedMealPlan');
//     final planDate = prefs.getString('cachedMealPlanDate') ?? '';
//     final now      = DateTime.now();
//     final todayStr = '${now.year}-${now.month.toString().padLeft(2, "0")}-${now.day.toString().padLeft(2, "0")}';
//     final planIsToday = planDate == todayStr;

//     final plan    = (cached != null && planIsToday)
//         ? (jsonDecode(cached) as Map<String, dynamic>)
//         : <String, dynamic>{};
//     final dt      = (plan['daily_totals'] as Map<String, dynamic>?) ?? {};
//     final planCal = (dt['calories'] ?? 0).toDouble();
//     final hasPlan = planCal > 0;

//     _dailyCalTarget = hasPlan ? planCal                                  : 0;
//     _proteinTarget  = hasPlan ? (dt['protein_g']       ?? 0).toDouble() : 0;
//     _carbsTarget    = hasPlan ? (dt['carbohydrates_g'] ?? 0).toDouble() : 0;
//     _fatTarget      = hasPlan ? (dt['fats_g']          ?? 0).toDouble() : 0;

//     if (userId.isNotEmpty) {
//       await Future.wait([
//         _fetchToday(userId, hasPlan),
//         _fetchWeek(userId),
//       ]);
//     }

//     if (mounted) setState(() => _isLoading = false);
//   }

//   Future<void> _fetchToday(String userId, bool hasPlan) async {
//     try {
//       final res = await http.get(
//         Uri.parse('${AppConfig.baseUrl}/daily/latest/$userId'),
//       ).timeout(const Duration(seconds: 8));
//       if (res.statusCode == 200) {
//         final d = jsonDecode(res.body) as Map<String, dynamic>;
//         final cal  = hasPlan ? (d['caloriesEaten'] ?? 0).toDouble() : 0.0;
//         final prot = hasPlan ? (d['proteinEaten']  ?? 0).toDouble() : 0.0;
//         final carb = hasPlan ? (d['carbsEaten']    ?? 0).toDouble() : 0.0;
//         final fat  = hasPlan ? (d['fatEaten']      ?? 0).toDouble() : 0.0;
//         _sleepHours  = (d['sleepDuration'] ?? 0).toDouble();
//         _waterLiters = (d['waterIntake']   ?? 0).toDouble();
//         if (mounted) {
//           context.read<AppState>().updateIntake(
//             calories: cal, protein: prot, carbs: carb, fat: fat,
//           );
//         }
//       }
//     } catch (_) {}
//   }

//   Future<void> _fetchWeek(String userId) async {
//     try {
//       final res = await http.get(
//         Uri.parse('${AppConfig.baseUrl}/daily/week/$userId'),
//       ).timeout(const Duration(seconds: 10));
//       if (res.statusCode == 200) {
//         final data = jsonDecode(res.body) as Map<String, dynamic>;
//         final days = (data['days'] as List<dynamic>?) ?? [];
//         final parsed = days.map((d) => _DayData.fromJson(d)).toList();

//         // Compute lifestyle averages only from days where follow-up was submitted
//         final withLifestyle = parsed.where((d) => d.hasLifestyleData).toList();
//         double sleep = 0, water = 0, stress = 0, effort = 0;
//         for (final d in withLifestyle) {
//           sleep  += d.sleepDuration;
//           water  += d.waterIntake;
//           stress += d.stressLevel;
//           effort += d.effortLevel;
//         }
//         final n = withLifestyle.isNotEmpty ? withLifestyle.length.toDouble() : 1.0;

//         if (mounted) {
//           setState(() {
//             _weekDays  = parsed;
//             _avgSleep  = withLifestyle.isEmpty ? 0 : sleep  / n;
//             _avgWater  = withLifestyle.isEmpty ? 0 : water  / n;
//             _avgStress = withLifestyle.isEmpty ? 0 : stress / n;
//             _avgEffort = withLifestyle.isEmpty ? 0 : effort / n;
//           });
//         }
//       }
//     } catch (_) {}
//   }

//   // ── Helpers ────────────────────────────────────────────────────────────────
//   double _pct(double val, double target) =>
//       target > 0 ? (val / target).clamp(0.0, 1.0) : 0.0;

//   Color get _bmiColor {
//     if (_bmi <= 0)   return Colors.grey;
//     if (_bmi < 18.5) return Colors.blue;
//     if (_bmi < 25)   return const Color(0xFF4F772D);
//     if (_bmi < 30)   return Colors.orange;
//     return Colors.red;
//   }

//   Color _scoreColor(int score) {
//     if (score >= 80) return const Color(0xFF4F772D);
//     if (score >= 50) return Colors.orange;
//     return Colors.red;
//   }

//   // ── Build ──────────────────────────────────────────────────────────────────
//   @override
//   Widget build(BuildContext context) {
//     final isDark   = Theme.of(context).brightness == Brightness.dark;
//     // context.watch → rebuild when food is checked in MealsTab
//     final appState = context.watch<AppState>();

//     // Compute live today score and weekly average
//     final todayScore = _dailyCalTarget > 0 ? _todayScore(appState) : null;
//     final weekAvgRaw = _weeklyAvgLive(appState);
//     final weekAvg    = weekAvgRaw.round();
//     final hasWeekData = _weekDays.any((d) => d.score != null)
//         || (_dailyCalTarget > 0);

//     return Scaffold(
//       backgroundColor: Theme.of(context).scaffoldBackgroundColor,
//       appBar: AppBar(
//         backgroundColor: Theme.of(context).scaffoldBackgroundColor,
//         elevation: 0,
//         leading: IconButton(
//           icon: Icon(Icons.arrow_back_ios_new,
//               color: isDark ? Colors.white : Colors.black, size: 20),
//           onPressed: () => Navigator.maybePop(context),
//         ),
//         title: Text('My Progress',
//             style: TextStyle(
//                 color: isDark ? Colors.white : Colors.black,
//                 fontWeight: FontWeight.bold, fontSize: 22)),
//         actions: [
//           IconButton(
//             icon: Icon(Icons.refresh_rounded,
//                 color: isDark ? Colors.white38 : Colors.black38),
//             onPressed: _loadAll,
//           ),
//         ],
//       ),
//       body: _isLoading
//           ? const Center(
//               child: CircularProgressIndicator(color: Color(0xFF90A955)))
//           : RefreshIndicator(
//               onRefresh: _loadAll,
//               child: SingleChildScrollView(
//                 physics: const AlwaysScrollableScrollPhysics(),
//                 padding: const EdgeInsets.all(20),
//                 child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [

//                   // ── Weekly commitment ──────────────────────────────────────
//                   _label('Weekly Commitment', isDark),
//                   const SizedBox(height: 12),
//                   _weeklyCard(isDark, weekAvg, hasWeekData, appState),
//                   const SizedBox(height: 24),

//                   // ── Daily adherence chart ──────────────────────────────────
//                   _label('Daily Adherence — Last 7 Days', isDark),
//                   const SizedBox(height: 12),
//                   _barChart(isDark, todayScore),
//                   const SizedBox(height: 24),

//                   // ── Today's intake ─────────────────────────────────────────
//                   _label("Today's Calorie Intake", isDark),
//                   const SizedBox(height: 12),
//                   _intakeCard(isDark, appState),
//                   const SizedBox(height: 24),

//                   // ── Macros ─────────────────────────────────────────────────
//                   _label('Macros Progress', isDark),
//                   const SizedBox(height: 12),
//                   _macrosCard(isDark, appState),
//                   const SizedBox(height: 24),

//                   // ── BMI ────────────────────────────────────────────────────
//                   _label('Body Mass Index', isDark),
//                   const SizedBox(height: 12),
//                   _bmiCard(isDark),
//                   const SizedBox(height: 24),

//                   // ── Body composition ───────────────────────────────────────
//                   _label('Body Composition', isDark),
//                   const SizedBox(height: 12),
//                   _compositionGrid(isDark),
//                   const SizedBox(height: 24),

//                   // ── Weekly profile update reminder ─────────────────────────
//                   _profileUpdateReminder(isDark),
//                   const SizedBox(height: 24),

//                   // ── Weekly lifestyle averages ──────────────────────────────
//                   _label('Weekly Lifestyle Averages', isDark),
//                   const SizedBox(height: 12),
//                   _weeklyLifestyleCard(isDark),
//                   const SizedBox(height: 24),

//                   // ── Vitals ─────────────────────────────────────────────────
//                   _label("Today's Vitals", isDark),
//                   const SizedBox(height: 12),
//                   _vitalsCard(isDark),
//                   const SizedBox(height: 30),
//                 ]),
//               ),
//             ),
//     );
//   }

//   Widget _label(String text, bool isDark) => Text(text,
//       style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold,
//           color: isDark ? Colors.white : Colors.black));

//   // ── Weekly commitment card ─────────────────────────────────────────────────
//   Widget _weeklyCard(bool isDark, int weekAvg, bool hasData,
//       AppState appState) {
//     final color = hasData ? _scoreColor(weekAvg) : Colors.grey;
//     // Count how many days have data this week (past + today if active)
//     final todayHasData = _dailyCalTarget > 0;
//     final pastDays     = _weekDays.where((d) =>
//         d.date != _todayStrLocal() && d.score != null).length;
//     final totalLogged  = pastDays + (todayHasData ? 1 : 0);

//     return _card(isDark, child: Row(children: [
//       // Circle — sized larger so the percentage text fits comfortably
//       SizedBox(
//         width: 100, height: 100,
//         child: Stack(alignment: Alignment.center, children: [
//           SizedBox(
//             width: 100, height: 100,
//             child: CircularProgressIndicator(
//               value: hasData ? (weekAvg / 100.0).clamp(0.0, 1.0) : 0,
//               strokeWidth: 9,
//               color: color,
//               backgroundColor: color.withValues(alpha: 0.12),
//               strokeCap: StrokeCap.round,
//             ),
//           ),
//           Column(mainAxisAlignment: MainAxisAlignment.center, children: [
//             Text(
//               hasData ? '$weekAvg%' : '—',
//               style: TextStyle(
//                   fontSize: hasData ? 22 : 28,
//                   fontWeight: FontWeight.bold,
//                   color: isDark ? Colors.white : Colors.black),
//             ),
//             Text('weekly avg',
//                 style: TextStyle(
//                     color: Colors.grey,
//                     fontSize: 9,
//                     fontWeight: FontWeight.w500)),
//           ]),
//         ]),
//       ),
//       const SizedBox(width: 18),
//       Expanded(child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start, children: [
//         Text('This Week',
//             style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold,
//                 color: isDark ? Colors.white : Colors.black)),
//         const SizedBox(height: 6),
//         Text(
//           hasData
//               ? weekAvg >= 80 ? '🏆 Excellent commitment!'
//                 : weekAvg >= 60 ? '👍 Good progress, keep going!'
//                 : weekAvg >= 40 ? '💪 Stay consistent!'
//                 : '📈 Every checked meal counts'
//               : 'Generate a plan and\nstart checking off meals.',
//           style: const TextStyle(
//               fontSize: 12, color: Colors.grey, height: 1.4),
//         ),
//         const SizedBox(height: 10),
//         // Days summary chips
//         Wrap(spacing: 6, children: [
//           _badge('$totalLogged / 7 days', const Color(0xFF90A955)),
//           if (_dailyCalTarget > 0)
//             _badge('Today active', Colors.blueAccent),
//         ]),
//       ])),
//     ]));
//   }

//   Widget _badge(String text, Color color) => Container(
//         padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
//         decoration: BoxDecoration(
//           color: color.withValues(alpha: 0.12),
//           borderRadius: BorderRadius.circular(8),
//         ),
//         child: Text(text,
//             style: TextStyle(fontSize: 11, color: color,
//                 fontWeight: FontWeight.w600)),
//       );

//   // ── Bar chart ──────────────────────────────────────────────────────────────
//   Widget _barChart(bool isDark, int? todayLiveScore) {
//     return _card(isDark, child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start, children: [
//       // Legend
//       Wrap(spacing: 12, children: [
//         _legendItem(const Color(0xFF4F772D), '≥80% Excellent'),
//         _legendItem(Colors.orange,           '50–79% Good'),
//         _legendItem(Colors.red,              '<50% Needs work'),
//         _legendItem(Colors.grey,             'No data'),
//       ]),
//       const SizedBox(height: 16),
//       // Bars
//       SizedBox(
//         height: 150,
//         child: _weekDays.isEmpty
//             ? Center(child: Text('No data yet',
//                 style: TextStyle(
//                     color: isDark ? Colors.white38 : Colors.grey)))
//             : Row(
//                 crossAxisAlignment: CrossAxisAlignment.end,
//                 mainAxisAlignment: MainAxisAlignment.spaceAround,
//                 children: _weekDays.map((day) {
//                   final isToday  = day.date == _todayStrLocal();
//                   // Use live score for today, server score for past days
//                   final score    = isToday ? todayLiveScore : day.score;
//                   return _dayBar(day, score, isToday, isDark);
//                 }).toList(),
//               ),
//       ),
//       const SizedBox(height: 8),
//       // Day labels
//       Row(
//         mainAxisAlignment: MainAxisAlignment.spaceAround,
//         children: _weekDays.map((day) {
//           final isToday = day.date == _todayStrLocal();
//           return SizedBox(
//             width: 36,
//             child: Text(
//               isToday ? 'Today' : day.dayLabel,
//               textAlign: TextAlign.center,
//               style: TextStyle(
//                   fontSize: isToday ? 9 : 11,
//                   fontWeight: isToday
//                       ? FontWeight.bold : FontWeight.normal,
//                   color: isToday
//                       ? const Color(0xFF4F772D) : Colors.grey),
//             ),
//           );
//         }).toList(),
//       ),
//     ]));
//   }

//   Widget _legendItem(Color color, String label) => Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Container(width: 8, height: 8,
//               decoration: BoxDecoration(
//                   color: color, shape: BoxShape.circle)),
//           const SizedBox(width: 4),
//           Text(label,
//               style: const TextStyle(color: Colors.grey, fontSize: 10)),
//         ],
//       );

//   Widget _dayBar(_DayData day, int? score, bool isToday, bool isDark) {
//     final hasScore  = score != null;
//     final barColor  = hasScore
//         ? _scoreColor(score)
//         : Colors.grey.withValues(alpha: 0.25);
//     final barHeight = hasScore
//         ? (score / 100.0 * 110).clamp(6.0, 110.0)
//         : 6.0;

//     return SizedBox(
//       width: 36,
//       child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
//         if (hasScore) ...[
//           Text('$score',
//               style: TextStyle(
//                   fontSize: 9, fontWeight: FontWeight.bold,
//                   color: barColor)),
//           const SizedBox(height: 2),
//         ],
//         AnimatedContainer(
//           duration: const Duration(milliseconds: 500),
//           curve: Curves.easeOut,
//           height: barHeight,
//           width: isToday ? 22 : 18,
//           decoration: BoxDecoration(
//             color: barColor,
//             borderRadius: BorderRadius.circular(5),
//             border: isToday
//                 ? Border.all(color: const Color(0xFF4F772D), width: 1.5)
//                 : null,
//           ),
//         ),
//       ]),
//     );
//   }

//   // ── Today's calorie intake ─────────────────────────────────────────────────
//   Widget _intakeCard(bool isDark, AppState appState) {
//     final target    = _dailyCalTarget > 0 ? _dailyCalTarget : 0.0;
//     final eaten     = appState.caloriesEaten;
//     final pct       = target > 0 ? _pct(eaten, target) : 0.0;
//     final over      = target > 0 && eaten > target;
//     final color     = over ? Colors.red : const Color(0xFF90A955);
//     final remaining = target > 0
//         ? (target - eaten).clamp(0.0, double.infinity)
//         : 0.0;

//     return _card(isDark, child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start, children: [
//       Row(children: [
//         Expanded(child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start, children: [
//           Text(target > 0 ? eaten.toStringAsFixed(0) : '—',
//               style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900,
//                   color: target > 0 ? color : Colors.grey)),
//           Text(target > 0 ? 'kcal eaten today' : 'Generate a plan first',
//               style: TextStyle(
//                   color: isDark ? Colors.white54 : Colors.grey,
//                   fontSize: 13)),
//         ])),
//         if (target > 0) Column(crossAxisAlignment: CrossAxisAlignment.end,
//             children: [
//           const Text('Target',
//               style: TextStyle(fontSize: 11, color: Colors.grey)),
//           Text('${target.toStringAsFixed(0)} kcal',
//               style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold,
//                   color: isDark ? Colors.white : Colors.black)),
//           const SizedBox(height: 4),
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
//             decoration: BoxDecoration(
//               color: color.withValues(alpha: 0.12),
//               borderRadius: BorderRadius.circular(6)),
//             child: Text(
//               over
//                   ? '+${(eaten - target).toStringAsFixed(0)} over'
//                   : '${remaining.toStringAsFixed(0)} left',
//               style: TextStyle(fontSize: 10, color: color,
//                   fontWeight: FontWeight.bold)),
//           ),
//         ]),
//       ]),
//       if (target > 0) ...[
//         const SizedBox(height: 14),
//         ClipRRect(
//           borderRadius: BorderRadius.circular(6),
//           child: LinearProgressIndicator(
//             value: pct, minHeight: 10,
//             backgroundColor: isDark ? Colors.white12 : Colors.grey.shade100,
//             valueColor: AlwaysStoppedAnimation(color),
//           ),
//         ),
//         const SizedBox(height: 6),
//         Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
//           Text('${(pct * 100).toStringAsFixed(0)}% of daily goal',
//               style: const TextStyle(color: Colors.grey, fontSize: 11)),
//           if (_fitnessGoal.isNotEmpty)
//             Text(_fitnessGoal,
//                 style: const TextStyle(fontSize: 11,
//                     color: Color(0xFF90A955), fontWeight: FontWeight.w600)),
//         ]),
//       ],
//     ]));
//   }

//   // ── Macros ─────────────────────────────────────────────────────────────────
//   Widget _macrosCard(bool isDark, AppState appState) =>
//       _card(isDark, child: Column(children: [
//     _macroBar('Protein',       appState.proteinEaten, _proteinTarget,
//         'g', Colors.blueAccent,   isDark),
//     const SizedBox(height: 16),
//     _macroBar('Carbohydrates', appState.carbsEaten,   _carbsTarget,
//         'g', Colors.orangeAccent, isDark),
//     const SizedBox(height: 16),
//     _macroBar('Fat',           appState.fatEaten,     _fatTarget,
//         'g', Colors.pinkAccent,   isDark),
//   ]));

//   Widget _macroBar(String label, double eaten, double target,
//       String unit, Color color, bool isDark) {
//     final pct  = _pct(eaten, target);
//     final tStr = target > 0 ? target.toStringAsFixed(0) : '—';
//     return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//       Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
//         Text(label,
//             style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13,
//                 color: isDark ? Colors.white : Colors.black)),
//         Text('${eaten.toStringAsFixed(0)} / $tStr$unit',
//             style: const TextStyle(color: Colors.grey, fontSize: 12)),
//       ]),
//       const SizedBox(height: 6),
//       ClipRRect(
//         borderRadius: BorderRadius.circular(6),
//         child: LinearProgressIndicator(
//           value: pct, minHeight: 8,
//           backgroundColor: color.withValues(alpha: 0.10),
//           valueColor: AlwaysStoppedAnimation(color),
//         ),
//       ),
//     ]);
//   }

//   // ── BMI ────────────────────────────────────────────────────────────────────
//   Widget _bmiCard(bool isDark) => _card(isDark, child: Column(children: [
//     Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
//       Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//         const Text('BMI Score',
//             style: TextStyle(color: Colors.grey, fontSize: 13)),
//         const SizedBox(height: 4),
//         Text(_bmi > 0 ? _bmi.toStringAsFixed(1) : '—',
//             style: TextStyle(fontSize: 40, fontWeight: FontWeight.w900,
//                 color: isDark ? Colors.white : Colors.black)),
//         Text(_bmiCategory.isNotEmpty ? _bmiCategory : '—',
//             style: TextStyle(color: _bmiColor,
//                 fontWeight: FontWeight.w600, fontSize: 14)),
//       ]),
//       Container(
//         padding: const EdgeInsets.all(16),
//         decoration: BoxDecoration(
//           color: _bmiColor.withValues(alpha: 0.10),
//           shape: BoxShape.circle),
//         child: Icon(Icons.speed, color: _bmiColor, size: 32),
//       ),
//     ]),
//     const SizedBox(height: 20),
//     LayoutBuilder(builder: (_, c) {
//       final ptr = _bmi > 0 ? ((_bmi - 15) / 25).clamp(0.0, 1.0) : 0.0;
//       return Stack(clipBehavior: Clip.none, children: [
//         Container(
//           height: 10,
//           decoration: BoxDecoration(
//             borderRadius: BorderRadius.circular(10),
//             gradient: const LinearGradient(colors: [
//               Colors.blue, Color(0xFF4F772D), Colors.orange, Colors.red,
//             ]),
//           ),
//         ),
//         if (_bmi > 0)
//           Positioned(
//             left: (c.maxWidth * ptr - 9).clamp(0.0, c.maxWidth - 18),
//             top: -5,
//             child: Icon(Icons.arrow_drop_down,
//                 color: isDark ? Colors.white : Colors.black, size: 26),
//           ),
//       ]);
//     }),
//     const SizedBox(height: 5),
//     const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
//       Text('Underweight',
//           style: TextStyle(color: Colors.blue, fontSize: 9)),
//       Text('Normal',
//           style: TextStyle(color: Color(0xFF4F772D), fontSize: 9)),
//       Text('Overweight',
//           style: TextStyle(color: Colors.orange, fontSize: 9)),
//       Text('Obese',
//           style: TextStyle(color: Colors.red, fontSize: 9)),
//     ]),
//   ]));

//   // ── Body composition grid ──────────────────────────────────────────────────
//   Widget _compositionGrid(bool isDark) {
//     final fatMass = (_weight > 0 && _leanMassKg > 0)
//         ? (_weight - _leanMassKg) : 0.0;
//     return GridView.count(
//       shrinkWrap: true,
//       physics: const NeverScrollableScrollPhysics(),
//       crossAxisCount: 2,
//       crossAxisSpacing: 12, mainAxisSpacing: 12,
//       childAspectRatio: 1.6,
//       children: [
//         _metricTile('Weight',    _weight > 0     ? _weight.toStringAsFixed(1)     : '—', 'kg',   Icons.scale,                          Colors.blue,             isDark),
//         _metricTile('Height',    _height > 0     ? _height.toStringAsFixed(0)     : '—', 'cm',   Icons.height,                         Colors.purple,           isDark),
//         _metricTile('Body Fat',  _bodyFatPct > 0 ? _bodyFatPct.toStringAsFixed(1) : '—', '%',    Icons.percent,                        Colors.deepOrangeAccent, isDark),
//         _metricTile('Lean Mass', _leanMassKg > 0 ? _leanMassKg.toStringAsFixed(1) : '—', 'kg',  Icons.fitness_center,                 const Color(0xFF4F772D), isDark),
//         _metricTile('Fat Mass',  fatMass > 0     ? fatMass.toStringAsFixed(1)     : '—', 'kg',   Icons.opacity,                        Colors.orange,           isDark),
//         _metricTile('Cal Target',_dailyCalTarget > 0 ? _dailyCalTarget.toStringAsFixed(0) : '—', 'kcal', Icons.local_fire_department_outlined, const Color(0xFF90A955), isDark),
//       ],
//     );
//   }

//   Widget _metricTile(String label, String value, String unit,
//       IconData icon, Color color, bool isDark) =>
//       Container(
//         padding: const EdgeInsets.all(14),
//         decoration: BoxDecoration(
//           color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
//           borderRadius: BorderRadius.circular(18),
//           border: Border.all(
//               color: isDark ? Colors.white10 : Colors.grey.shade100),
//         ),
//         child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//           Icon(icon, color: color, size: 18),
//           const Spacer(),
//           Row(crossAxisAlignment: CrossAxisAlignment.baseline,
//               textBaseline: TextBaseline.alphabetic, children: [
//             Flexible(child: Text(value,
//                 style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold,
//                     color: isDark ? Colors.white : Colors.black),
//                 overflow: TextOverflow.ellipsis)),
//             if (unit.isNotEmpty) ...[
//               const SizedBox(width: 2),
//               Text(unit, style: const TextStyle(
//                   fontSize: 10, color: Colors.grey,
//                   fontWeight: FontWeight.w600)),
//             ],
//           ]),
//           Text(label, style: TextStyle(
//               color: Colors.grey.shade500, fontSize: 11)),
//         ]),
//       );

//   // ── Weekly profile update reminder ────────────────────────────────────────
//   Widget _profileUpdateReminder(bool isDark) {
//     return Container(
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: isDark
//             ? const Color(0xFF2D3E2F)
//             : const Color(0xFFE8F0E6),
//         borderRadius: BorderRadius.circular(18),
//         border: Border.all(
//             color: const Color(0xFF4F772D).withValues(alpha: 0.25)),
//       ),
//       child: Row(children: [
//         Container(
//           padding: const EdgeInsets.all(10),
//           decoration: BoxDecoration(
//             color: const Color(0xFF90A955).withValues(alpha: 0.15),
//             shape: BoxShape.circle,
//           ),
//           child: const Icon(Icons.calendar_month_outlined,
//               color: Color(0xFF4F772D), size: 22),
//         ),
//         const SizedBox(width: 14),
//         const Expanded(child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start, children: [
//           Text('Update your profile weekly',
//               style: TextStyle(
//                   fontWeight: FontWeight.bold,
//                   fontSize: 14,
//                   color: Color(0xFF4F772D))),
//           SizedBox(height: 4),
//           Text(
//             'Weigh yourself every week and update your weight in Profile → Edit Profile. '
//             'Your meal plan and calorie targets will recalculate automatically '
//             'to keep your progress on track.',
//             style: TextStyle(
//                 color: Colors.grey, fontSize: 12, height: 1.45),
//           ),
//         ])),
//       ]),
//     );
//   }

//   // ── Vitals ─────────────────────────────────────────────────────────────────
//   // ── Weekly lifestyle card — chart + averages ─────────────────────────────
//   Widget _weeklyLifestyleCard(bool isDark) {
//     final daysWithData = _weekDays.where((d) => d.hasLifestyleData).toList();
//     final hasData = daysWithData.isNotEmpty;

//     return _card(isDark, child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start, children: [

//       // ── Average stat chips ───────────────────────────────────────────────
//       if (hasData) ...[
//         Row(children: [
//           _avgChip(Icons.bedtime_rounded,
//               '${_avgSleep.toStringAsFixed(1)}h', 'Sleep',
//               _avgSleep >= 7 ? const Color(0xFF4F772D) : Colors.orange,
//               isDark),
//           const SizedBox(width: 8),
//           _avgChip(Icons.water_drop_outlined,
//               '${_avgWater.toStringAsFixed(1)}L', 'Water',
//               _avgWater >= 2 ? const Color(0xFF4F772D) : Colors.orange,
//               isDark),
//           const SizedBox(width: 8),
//           _avgChip(Icons.sentiment_neutral_outlined,
//               '${_avgStress.toStringAsFixed(1)}/5', 'Stress',
//               _avgStress <= 2.5 ? const Color(0xFF4F772D)
//                   : _avgStress <= 3.5 ? Colors.orange : Colors.red,
//               isDark),
//           const SizedBox(width: 8),
//           _avgChip(Icons.directions_run_outlined,
//               '${_avgEffort.toStringAsFixed(1)}/5', 'Activity',
//               _avgEffort >= 3 ? const Color(0xFF4F772D) : Colors.orange,
//               isDark),
//         ]),
//         const SizedBox(height: 18),
//       ],

//       // ── Daily sleep chart (bar per day) ─────────────────────────────────
//       Text('Sleep per day (hours)',
//           style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13,
//               color: isDark ? Colors.white : Colors.black)),
//       const SizedBox(height: 10),
//       _lifestyleChart(
//         days: _weekDays,
//         getValue: (d) => d.sleepDuration,
//         maxValue: 10,
//         color: Colors.purpleAccent,
//         goodThreshold: 7,
//         unit: 'h',
//         isDark: isDark,
//       ),
//       const SizedBox(height: 18),

//       // ── Daily water chart ────────────────────────────────────────────────
//       Text('Water per day (litres)',
//           style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13,
//               color: isDark ? Colors.white : Colors.black)),
//       const SizedBox(height: 10),
//       _lifestyleChart(
//         days: _weekDays,
//         getValue: (d) => d.waterIntake,
//         maxValue: 4,
//         color: Colors.blueAccent,
//         goodThreshold: 2,
//         unit: 'L',
//         isDark: isDark,
//       ),
//       const SizedBox(height: 18),

//       // ── Stress & Activity side by side bars ──────────────────────────────
//       Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
//         Expanded(child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start, children: [
//           Text('Avg Stress',
//               style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12,
//                   color: isDark ? Colors.white : Colors.black)),
//           const SizedBox(height: 6),
//           _simpleBar(
//             _avgStress, 5,
//             _avgStress <= 2.5 ? const Color(0xFF4F772D)
//                 : _avgStress <= 3.5 ? Colors.orange : Colors.red,
//             '${_avgStress.toStringAsFixed(1)}/5',
//             isDark,
//           ),
//         ])),
//         const SizedBox(width: 14),
//         Expanded(child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start, children: [
//           Text('Avg Activity',
//               style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12,
//                   color: isDark ? Colors.white : Colors.black)),
//           const SizedBox(height: 6),
//           _simpleBar(
//             _avgEffort, 5,
//             _avgEffort >= 3 ? const Color(0xFF4F772D) : Colors.orange,
//             '${_avgEffort.toStringAsFixed(1)}/5',
//             isDark,
//           ),
//         ])),
//       ]),

//       if (!hasData) ...[
//         const SizedBox(height: 10),
//         Center(child: Text(
//           'Submit your daily follow-up to see weekly lifestyle data',
//           textAlign: TextAlign.center,
//           style: TextStyle(color: Colors.grey, fontSize: 12, height: 1.5),
//         )),
//       ],
//     ]));
//   }

//   // ── Average chip ──────────────────────────────────────────────────────────
//   Widget _avgChip(IconData icon, String value, String label,
//       Color color, bool isDark) =>
//       Expanded(child: Container(
//         padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
//         decoration: BoxDecoration(
//           color: color.withValues(alpha: 0.10),
//           borderRadius: BorderRadius.circular(12),
//         ),
//         child: Column(children: [
//           Icon(icon, color: color, size: 14),
//           const SizedBox(height: 4),
//           Text(value, style: TextStyle(
//               fontSize: 13, fontWeight: FontWeight.bold,
//               color: isDark ? Colors.white : Colors.black)),
//           Text(label, style: const TextStyle(
//               fontSize: 9, color: Colors.grey)),
//         ]),
//       ));

//   // ── Bar chart for a lifestyle metric across 7 days ────────────────────────
//   Widget _lifestyleChart({
//     required List<_DayData> days,
//     required double Function(_DayData) getValue,
//     required double maxValue,
//     required Color color,
//     required double goodThreshold,
//     required String unit,
//     required bool isDark,
//   }) {
//     final todayStr = _todayStrLocal();
//     return SizedBox(
//       height: 90,
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.end,
//         mainAxisAlignment: MainAxisAlignment.spaceAround,
//         children: days.map((day) {
//           final val      = day.hasLifestyleData ? getValue(day) : 0.0;
//           final isToday  = day.date == todayStr;
//           final barH     = day.hasLifestyleData
//               ? (val / maxValue * 65).clamp(4.0, 65.0) : 4.0;
//           final barColor = !day.hasLifestyleData
//               ? Colors.grey.withValues(alpha: 0.2)
//               : val >= goodThreshold ? color : Colors.orange;

//           return SizedBox(
//             width: 36,
//             child: Column(
//                 mainAxisAlignment: MainAxisAlignment.end, children: [
//               if (day.hasLifestyleData)
//                 Text('${val.toStringAsFixed(1)}',
//                     style: TextStyle(fontSize: 8,
//                         color: barColor, fontWeight: FontWeight.bold)),
//               const SizedBox(height: 2),
//               AnimatedContainer(
//                 duration: const Duration(milliseconds: 500),
//                 curve: Curves.easeOut,
//                 height: barH,
//                 width: isToday ? 22 : 16,
//                 decoration: BoxDecoration(
//                   color: barColor,
//                   borderRadius: BorderRadius.circular(4),
//                   border: isToday
//                       ? Border.all(color: color, width: 1.5)
//                       : null,
//                 ),
//               ),
//               const SizedBox(height: 4),
//               Text(isToday ? 'Today' : day.dayLabel,
//                   style: TextStyle(
//                       fontSize: isToday ? 8 : 10,
//                       color: isToday ? color : Colors.grey,
//                       fontWeight: isToday
//                           ? FontWeight.bold : FontWeight.normal)),
//             ]),
//           );
//         }).toList(),
//       ),
//     );
//   }

//   // ── Simple horizontal progress bar ────────────────────────────────────────
//   Widget _simpleBar(double value, double max, Color color,
//       String label, bool isDark) {
//     final pct = (value / max).clamp(0.0, 1.0);
//     return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//       Text(label, style: TextStyle(
//           fontSize: 14, fontWeight: FontWeight.bold,
//           color: isDark ? Colors.white : Colors.black)),
//       const SizedBox(height: 6),
//       ClipRRect(
//         borderRadius: BorderRadius.circular(6),
//         child: LinearProgressIndicator(
//           value: pct, minHeight: 10,
//           backgroundColor: color.withValues(alpha: 0.12),
//           valueColor: AlwaysStoppedAnimation(color),
//         ),
//       ),
//     ]);
//   }

//   Widget _vitalsCard(bool isDark) => _card(isDark, child: Row(
//         mainAxisAlignment: MainAxisAlignment.spaceAround,
//         children: [
//       _vitalCol(Icons.bedtime_rounded,
//           _sleepHours > 0 ? '${_sleepHours.toStringAsFixed(1)}h' : '—',
//           'Sleep', Colors.purpleAccent, isDark),
//       Container(width: 1, height: 50,
//           color: isDark ? Colors.white12 : Colors.grey.shade200),
//       _vitalCol(Icons.water_drop_outlined,
//           _waterLiters > 0 ? '${_waterLiters.toStringAsFixed(1)}L' : '—',
//           'Water', Colors.blue, isDark),
//       Container(width: 1, height: 50,
//           color: isDark ? Colors.white12 : Colors.grey.shade200),
//       _vitalCol(Icons.monitor_heart_outlined,
//           _bmi > 0 ? _bmi.toStringAsFixed(1) : '—',
//           'BMI', _bmiColor, isDark),
//     ],
//   ));

//   Widget _vitalCol(IconData icon, String value, String label,
//       Color color, bool isDark) =>
//       Column(children: [
//         Icon(icon, color: color, size: 24),
//         const SizedBox(height: 6),
//         Text(value,
//             style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold,
//                 color: isDark ? Colors.white : Colors.black)),
//         Text(label,
//             style: const TextStyle(color: Colors.grey, fontSize: 11)),
//       ]);

//   Widget _card(bool isDark, {required Widget child}) => Container(
//         padding: const EdgeInsets.all(18),
//         decoration: BoxDecoration(
//           color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
//           borderRadius: BorderRadius.circular(22),
//           boxShadow: isDark ? [] : [BoxShadow(
//               color: Colors.black.withValues(alpha: 0.04),
//               blurRadius: 10, offset: const Offset(0, 4))],
//           border: isDark ? Border.all(color: Colors.white10) : null,
//         ),
//         child: child,
//       );
// }

// // ── Day data model ─────────────────────────────────────────────────────────
// class _DayData {
//   final String date;
//   final String dayLabel;
//   final bool   hasData;
//   final bool   hasLifestyleData; // true only when follow-up was submitted
//   final int?   score;
//   final int    checkedCount;
//   final double sleepDuration;
//   final double waterIntake;
//   final double stressLevel;
//   final double effortLevel;

//   const _DayData({
//     required this.date,
//     required this.dayLabel,
//     required this.hasData,
//     required this.hasLifestyleData,
//     required this.score,
//     required this.checkedCount,
//     required this.sleepDuration,
//     required this.waterIntake,
//     required this.stressLevel,
//     required this.effortLevel,
//   });

//   factory _DayData.fromJson(Map<String, dynamic> j) => _DayData(
//     date:             j['date']             as String? ?? '',
//     dayLabel:         j['dayLabel']         as String? ?? '',
//     hasData:          j['hasData']          as bool?   ?? false,
//     hasLifestyleData: j['hasLifestyleData'] as bool?   ?? false,
//     score:            j['score']            as int?,
//     checkedCount:     (j['checkedCount']     ?? 0) as int,
//     sleepDuration:    ((j['sleepDuration']   ?? 0) as num).toDouble(),
//     waterIntake:      ((j['waterIntake']     ?? 0) as num).toDouble(),
//     stressLevel:      ((j['stressLevel']     ?? 0) as num).toDouble(),
//     effortLevel:      ((j['physicalEffort']  ?? 0) as num).toDouble(),
//   );
// }







import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app_state.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../config.dart';

class ProgressTab extends StatefulWidget {
  const ProgressTab({super.key});

  @override
  State<ProgressTab> createState() => _ProgressTabState();
}

class _ProgressTabState extends State<ProgressTab> {
  bool _isLoading = true;

  // ── Profile ────────────────────────────────────────────────────────────────
  double _bmi          = 0;
  String _bmiCategory  = '';
  double _bodyFatPct   = 0;
  double _weight       = 0;
  double _height       = 0;
  double _leanMassKg   = 0;
  String _fitnessGoal  = '';

  // ── Today's plan targets ───────────────────────────────────────────────────
  double _dailyCalTarget = 0;
  double _proteinTarget  = 0;
  double _carbsTarget    = 0;
  double _fatTarget      = 0;

  // ── Vitals ─────────────────────────────────────────────────────────────────
  double _sleepHours  = 0;
  double _waterLiters = 0;

  // ── Weekly history ─────────────────────────────────────────────────────────
  List<_DayData> _weekDays = [];

  // ── Weekly lifestyle averages ─────────────────────────────────────────
  double _avgSleep  = 0;
  double _avgWater  = 0;
  double _avgStress = 0;
  double _avgEffort = 0;

  int _lastReloadCount   = 0;
  int _lastVitalsVersion = 0;
  int _lastPlanVersion   = 0;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final appState = context.read<AppState>();
    // Reload whenever vitals, plan, or general reload changes
    if (appState.vitalsVersion != _lastVitalsVersion ||
        appState.planVersion   != _lastPlanVersion   ||
        appState.reloadCount   != _lastReloadCount) {
      _lastVitalsVersion = appState.vitalsVersion;
      _lastPlanVersion   = appState.planVersion;
      _lastReloadCount   = appState.reloadCount;
      if (!_isLoading) _loadAll();
    }
  }

  // ── Today's score computed live from AppState + plan targets ──────────────
  // This updates instantly when food is checked without a server round-trip
  int _todayScore(AppState appState) {
    if (_dailyCalTarget <= 0) return 0;
    final calScore  = _dailyCalTarget  > 0 ? (appState.caloriesEaten / _dailyCalTarget).clamp(0.0, 1.0)  * 40 : 0.0;
    final protScore = _proteinTarget   > 0 ? (appState.proteinEaten  / _proteinTarget).clamp(0.0, 1.0)   * 20 : 0.0;
    final carbScore = _carbsTarget     > 0 ? (appState.carbsEaten    / _carbsTarget).clamp(0.0, 1.0)     * 20 : 0.0;
    final fatScore  = _fatTarget       > 0 ? (appState.fatEaten      / _fatTarget).clamp(0.0, 1.0)       * 20 : 0.0;
    return (calScore + protScore + carbScore + fatScore).round();
  }

  // ── Weekly avg computed live: past days from server + today from AppState ──
  double _weeklyAvgLive(AppState appState) {
    final todayStr = _todayStrLocal();
    int total = 0;
    int count = 0;

    for (final day in _weekDays) {
      if (day.date == todayStr) {
        // Today: use live AppState score
        if (_dailyCalTarget > 0) {
          total += _todayScore(appState);
          count++;
        }
      } else if (day.score != null) {
        total += day.score!;
        count++;
      }
    }

    if (count == 0) return 0;
    return total / count;
  }

  String _todayStrLocal() {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, "0")}-${n.day.toString().padLeft(2, "0")}';
  }

  Future<void> _loadAll() async {
    setState(() => _isLoading = true);

    final prefs  = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? '';

    // Profile
    _bmi         = prefs.getDouble('bmi')         ?? 0;
    _bmiCategory = prefs.getString('bmiCategory') ?? '';
    _bodyFatPct  = prefs.getDouble('bodyFatPct')  ?? 0;
    _weight      = prefs.getDouble('weight')      ?? 0;
    _height      = prefs.getDouble('height')      ?? 0;
    _leanMassKg  = prefs.getDouble('leanMassKg')  ?? 0;

    const goalLabels = {
      'lose_weight': 'Lose Weight', 'maintain_weight': 'Maintain Weight',
      'gain_weight': 'Gain Weight', 'build_muscle': 'Build Muscle',
    };
    _fitnessGoal = goalLabels[prefs.getString('fitnessGoal') ?? ''] ?? '';

    // Plan targets from cache
    final cached   = prefs.getString('cachedMealPlan');
    final planDate = prefs.getString('cachedMealPlanDate') ?? '';
    final now      = DateTime.now();
    final todayStr = '${now.year}-${now.month.toString().padLeft(2, "0")}-${now.day.toString().padLeft(2, "0")}';
    final planIsToday = planDate == todayStr;

    final plan    = (cached != null && planIsToday)
        ? (jsonDecode(cached) as Map<String, dynamic>)
        : <String, dynamic>{};
    final dt      = (plan['daily_totals'] as Map<String, dynamic>?) ?? {};
    final planCal = (dt['calories'] ?? 0).toDouble();
    final hasPlan = planCal > 0;

    _dailyCalTarget = hasPlan ? planCal                                  : 0;
    _proteinTarget  = hasPlan ? (dt['protein_g']       ?? 0).toDouble() : 0;
    _carbsTarget    = hasPlan ? (dt['carbohydrates_g'] ?? 0).toDouble() : 0;
    _fatTarget      = hasPlan ? (dt['fats_g']          ?? 0).toDouble() : 0;

    if (userId.isNotEmpty) {
      await Future.wait([
        _fetchToday(userId, hasPlan),
        _fetchWeek(userId),
      ]);
    }

    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _fetchToday(String userId, bool hasPlan) async {
    try {
      final res = await http.get(
        Uri.parse('${AppConfig.baseUrl}/daily/latest/$userId'),
      ).timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final d = jsonDecode(res.body) as Map<String, dynamic>;
        final cal  = hasPlan ? (d['caloriesEaten'] ?? 0).toDouble() : 0.0;
        final prot = hasPlan ? (d['proteinEaten']  ?? 0).toDouble() : 0.0;
        final carb = hasPlan ? (d['carbsEaten']    ?? 0).toDouble() : 0.0;
        final fat  = hasPlan ? (d['fatEaten']      ?? 0).toDouble() : 0.0;
        _sleepHours  = (d['sleepDuration'] ?? 0).toDouble();
        _waterLiters = (d['waterIntake']   ?? 0).toDouble();
        if (mounted) {
          context.read<AppState>().updateIntake(
            calories: cal, protein: prot, carbs: carb, fat: fat,
          );
        }
      }
    } catch (_) {}
  }

  Future<void> _fetchWeek(String userId) async {
    try {
      final res = await http.get(
        Uri.parse('${AppConfig.baseUrl}/daily/week/$userId'),
      ).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final days = (data['days'] as List<dynamic>?) ?? [];
        final parsed = days.map((d) => _DayData.fromJson(d)).toList();

        // Compute lifestyle averages only from days where follow-up was submitted
        final withLifestyle = parsed.where((d) => d.hasLifestyleData).toList();
        double sleep = 0, water = 0, stress = 0, effort = 0;
        for (final d in withLifestyle) {
          sleep  += d.sleepDuration;
          water  += d.waterIntake;
          stress += d.stressLevel;
          effort += d.effortLevel;
        }
        final n = withLifestyle.isNotEmpty ? withLifestyle.length.toDouble() : 1.0;

        if (mounted) {
          setState(() {
            _weekDays  = parsed;
            _avgSleep  = withLifestyle.isEmpty ? 0 : sleep  / n;
            _avgWater  = withLifestyle.isEmpty ? 0 : water  / n;
            _avgStress = withLifestyle.isEmpty ? 0 : stress / n;
            _avgEffort = withLifestyle.isEmpty ? 0 : effort / n;
          });
        }
      }
    } catch (_) {}
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  double _pct(double val, double target) =>
      target > 0 ? (val / target).clamp(0.0, 1.0) : 0.0;

  Color get _bmiColor {
    if (_bmi <= 0)   return Colors.grey;
    if (_bmi < 18.5) return Colors.blue;
    if (_bmi < 25)   return const Color(0xFF4F772D);
    if (_bmi < 30)   return Colors.orange;
    return Colors.red;
  }

  Color _scoreColor(int score) {
    if (score >= 80) return const Color(0xFF4F772D);
    if (score >= 50) return Colors.orange;
    return Colors.red;
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isDark   = Theme.of(context).brightness == Brightness.dark;
    // context.watch → rebuild when food is checked in MealsTab
    final appState = context.watch<AppState>();

    // Compute live today score and weekly average
    final todayScore = _dailyCalTarget > 0 ? _todayScore(appState) : null;
    final weekAvgRaw = _weeklyAvgLive(appState);
    final weekAvg    = weekAvgRaw.round();
    final hasWeekData = _weekDays.any((d) => d.score != null)
        || (_dailyCalTarget > 0);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new,
              color: isDark ? Colors.white : Colors.black, size: 20),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: Text('My Progress',
            style: TextStyle(
                color: isDark ? Colors.white : Colors.black,
                fontWeight: FontWeight.bold, fontSize: 22)),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh_rounded,
                color: isDark ? Colors.white38 : Colors.black38),
            onPressed: _loadAll,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF90A955)))
          : RefreshIndicator(
              onRefresh: _loadAll,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                  // ── Weekly commitment ──────────────────────────────────────
                  _label('Weekly Commitment', isDark),
                  const SizedBox(height: 12),
                  _weeklyCard(isDark, weekAvg, hasWeekData, appState),
                  const SizedBox(height: 24),

                  // ── Daily adherence chart ──────────────────────────────────
                  _label('Daily Adherence — Last 7 Days', isDark),
                  const SizedBox(height: 12),
                  _barChart(isDark, todayScore),
                  const SizedBox(height: 24),

                  // ── Today's intake ─────────────────────────────────────────
                  _label("Today's Calorie Intake", isDark),
                  const SizedBox(height: 12),
                  _intakeCard(isDark, appState),
                  const SizedBox(height: 24),

                  // ── Macros ─────────────────────────────────────────────────
                  _label('Macros Progress', isDark),
                  const SizedBox(height: 12),
                  _macrosCard(isDark, appState),
                  const SizedBox(height: 24),

                  // ── BMI ────────────────────────────────────────────────────
                  _label('Body Mass Index', isDark),
                  const SizedBox(height: 12),
                  _bmiCard(isDark),
                  const SizedBox(height: 24),

                  // ── Body composition ───────────────────────────────────────
                  _label('Body Composition', isDark),
                  const SizedBox(height: 12),
                  _compositionGrid(isDark),
                  const SizedBox(height: 24),

                  // ── Weekly profile update reminder ─────────────────────────
                  _profileUpdateReminder(isDark),
                  const SizedBox(height: 24),

                  // ── Weekly lifestyle averages ──────────────────────────────
                  _label('Weekly Lifestyle Averages', isDark),
                  const SizedBox(height: 12),
                  _weeklyLifestyleCard(isDark),
                  const SizedBox(height: 24),

                  // ── Vitals ─────────────────────────────────────────────────
                  _label("Today's Vitals", isDark),
                  const SizedBox(height: 12),
                  _vitalsCard(isDark),
                  const SizedBox(height: 30),
                ]),
              ),
            ),
    );
  }

  Widget _label(String text, bool isDark) => Text(text,
      style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold,
          color: isDark ? Colors.white : Colors.black));

  // ── Weekly commitment card ─────────────────────────────────────────────────
  Widget _weeklyCard(bool isDark, int weekAvg, bool hasData,
      AppState appState) {
    final color = hasData ? _scoreColor(weekAvg) : Colors.grey;
    // Count how many days have data this week (past + today if active)
    final todayHasData = _dailyCalTarget > 0;
    final pastDays     = _weekDays.where((d) =>
        d.date != _todayStrLocal() && d.score != null).length;
    final totalLogged  = pastDays + (todayHasData ? 1 : 0);

    return _card(isDark, child: Row(children: [
      // Circle — sized larger so the percentage text fits comfortably
      SizedBox(
        width: 100, height: 100,
        child: Stack(alignment: Alignment.center, children: [
          SizedBox(
            width: 100, height: 100,
            child: CircularProgressIndicator(
              value: hasData ? (weekAvg / 100.0).clamp(0.0, 1.0) : 0,
              strokeWidth: 9,
              color: color,
              backgroundColor: color.withValues(alpha: 0.12),
              strokeCap: StrokeCap.round,
            ),
          ),
          Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(
              hasData ? '$weekAvg%' : '—',
              style: TextStyle(
                  fontSize: hasData ? 22 : 28,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black),
            ),
            Text('weekly avg',
                style: TextStyle(
                    color: Colors.grey,
                    fontSize: 9,
                    fontWeight: FontWeight.w500)),
          ]),
        ]),
      ),
      const SizedBox(width: 18),
      Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('This Week',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black)),
        const SizedBox(height: 6),
        Text(
          hasData
              ? weekAvg >= 80 ? '🏆 Excellent commitment!'
                : weekAvg >= 60 ? '👍 Good progress, keep going!'
                : weekAvg >= 40 ? '💪 Stay consistent!'
                : '📈 Every checked meal counts'
              : 'Generate a plan and\nstart checking off meals.',
          style: const TextStyle(
              fontSize: 12, color: Colors.grey, height: 1.4),
        ),
        const SizedBox(height: 10),
        // Days summary chips
        Wrap(spacing: 6, children: [
          _badge('$totalLogged / 7 days', const Color(0xFF90A955)),
          if (_dailyCalTarget > 0)
            _badge('Today active', Colors.blueAccent),
        ]),
      ])),
    ]));
  }

  Widget _badge(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(text,
            style: TextStyle(fontSize: 11, color: color,
                fontWeight: FontWeight.w600)),
      );

  // ── Bar chart ──────────────────────────────────────────────────────────────
  Widget _barChart(bool isDark, int? todayLiveScore) {
    return _card(isDark, child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
      // Legend
      Wrap(spacing: 12, children: [
        _legendItem(const Color(0xFF4F772D), '≥80% Excellent'),
        _legendItem(Colors.orange,           '50–79% Good'),
        _legendItem(Colors.red,              '<50% Needs work'),
        _legendItem(Colors.grey,             'No data'),
      ]),
      const SizedBox(height: 16),
      // Bars
      SizedBox(
        height: 150,
        child: _weekDays.isEmpty
            ? Center(child: Text('No data yet',
                style: TextStyle(
                    color: isDark ? Colors.white38 : Colors.grey)))
            : Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: _weekDays.map((day) {
                  final isToday  = day.date == _todayStrLocal();
                  // Use live score for today, server score for past days
                  final score    = isToday ? todayLiveScore : day.score;
                  return _dayBar(day, score, isToday, isDark);
                }).toList(),
              ),
      ),
      const SizedBox(height: 8),
      // Day labels
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: _weekDays.map((day) {
          final isToday = day.date == _todayStrLocal();
          return SizedBox(
            width: 36,
            child: Text(
              isToday ? 'Today' : day.dayLabel,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: isToday ? 9 : 11,
                  fontWeight: isToday
                      ? FontWeight.bold : FontWeight.normal,
                  color: isToday
                      ? const Color(0xFF4F772D) : Colors.grey),
            ),
          );
        }).toList(),
      ),
    ]));
  }

  Widget _legendItem(Color color, String label) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 8, height: 8,
              decoration: BoxDecoration(
                  color: color, shape: BoxShape.circle)),
          const SizedBox(width: 4),
          Text(label,
              style: const TextStyle(color: Colors.grey, fontSize: 10)),
        ],
      );

  Widget _dayBar(_DayData day, int? score, bool isToday, bool isDark) {
    final hasScore  = score != null;
    final barColor  = hasScore
        ? _scoreColor(score)
        : Colors.grey.withValues(alpha: 0.25);
    final barHeight = hasScore
        ? (score / 100.0 * 110).clamp(6.0, 110.0)
        : 6.0;

    return SizedBox(
      width: 36,
      child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
        if (hasScore) ...[
          Text('$score',
              style: TextStyle(
                  fontSize: 9, fontWeight: FontWeight.bold,
                  color: barColor)),
          const SizedBox(height: 2),
        ],
        AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOut,
          height: barHeight,
          width: isToday ? 22 : 18,
          decoration: BoxDecoration(
            color: barColor,
            borderRadius: BorderRadius.circular(5),
            border: isToday
                ? Border.all(color: const Color(0xFF4F772D), width: 1.5)
                : null,
          ),
        ),
      ]),
    );
  }

  // ── Today's calorie intake ─────────────────────────────────────────────────
  Widget _intakeCard(bool isDark, AppState appState) {
    final target    = _dailyCalTarget > 0 ? _dailyCalTarget : 0.0;
    final eaten     = appState.caloriesEaten;
    final pct       = target > 0 ? _pct(eaten, target) : 0.0;
    final over      = target > 0 && eaten > target;
    final color     = over ? Colors.red : const Color(0xFF90A955);
    final remaining = target > 0
        ? (target - eaten).clamp(0.0, double.infinity)
        : 0.0;

    return _card(isDark, child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(target > 0 ? eaten.toStringAsFixed(0) : '—',
              style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900,
                  color: target > 0 ? color : Colors.grey)),
          Text(target > 0 ? 'kcal eaten today' : 'Generate a plan first',
              style: TextStyle(
                  color: isDark ? Colors.white54 : Colors.grey,
                  fontSize: 13)),
        ])),
        if (target > 0) Column(crossAxisAlignment: CrossAxisAlignment.end,
            children: [
          const Text('Target',
              style: TextStyle(fontSize: 11, color: Colors.grey)),
          Text('${target.toStringAsFixed(0)} kcal',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black)),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6)),
            child: Text(
              over
                  ? '+${(eaten - target).toStringAsFixed(0)} over'
                  : '${remaining.toStringAsFixed(0)} left',
              style: TextStyle(fontSize: 10, color: color,
                  fontWeight: FontWeight.bold)),
          ),
        ]),
      ]),
      if (target > 0) ...[
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: pct, minHeight: 10,
            backgroundColor: isDark ? Colors.white12 : Colors.grey.shade100,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('${(pct * 100).toStringAsFixed(0)}% of daily goal',
              style: const TextStyle(color: Colors.grey, fontSize: 11)),
          if (_fitnessGoal.isNotEmpty)
            Text(_fitnessGoal,
                style: const TextStyle(fontSize: 11,
                    color: Color(0xFF90A955), fontWeight: FontWeight.w600)),
        ]),
      ],
    ]));
  }

  // ── Macros ─────────────────────────────────────────────────────────────────
  Widget _macrosCard(bool isDark, AppState appState) =>
      _card(isDark, child: Column(children: [
    _macroBar('Protein',       appState.proteinEaten, _proteinTarget,
        'g', Colors.blueAccent,   isDark),
    const SizedBox(height: 16),
    _macroBar('Carbohydrates', appState.carbsEaten,   _carbsTarget,
        'g', Colors.orangeAccent, isDark),
    const SizedBox(height: 16),
    _macroBar('Fat',           appState.fatEaten,     _fatTarget,
        'g', Colors.pinkAccent,   isDark),
  ]));

  Widget _macroBar(String label, double eaten, double target,
      String unit, Color color, bool isDark) {
    final pct  = _pct(eaten, target);
    final tStr = target > 0 ? target.toStringAsFixed(0) : '—';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label,
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13,
                color: isDark ? Colors.white : Colors.black)),
        Text('${eaten.toStringAsFixed(0)} / $tStr$unit',
            style: const TextStyle(color: Colors.grey, fontSize: 12)),
      ]),
      const SizedBox(height: 6),
      ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: LinearProgressIndicator(
          value: pct, minHeight: 8,
          backgroundColor: color.withValues(alpha: 0.10),
          valueColor: AlwaysStoppedAnimation(color),
        ),
      ),
    ]);
  }

  // ── BMI ────────────────────────────────────────────────────────────────────
  Widget _bmiCard(bool isDark) => _card(isDark, child: Column(children: [
    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('BMI Score',
            style: TextStyle(color: Colors.grey, fontSize: 13)),
        const SizedBox(height: 4),
        Text(_bmi > 0 ? _bmi.toStringAsFixed(1) : '—',
            style: TextStyle(fontSize: 40, fontWeight: FontWeight.w900,
                color: isDark ? Colors.white : Colors.black)),
        Text(_bmiCategory.isNotEmpty ? _bmiCategory : '—',
            style: TextStyle(color: _bmiColor,
                fontWeight: FontWeight.w600, fontSize: 14)),
      ]),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _bmiColor.withValues(alpha: 0.10),
          shape: BoxShape.circle),
        child: Icon(Icons.speed, color: _bmiColor, size: 32),
      ),
    ]),
    const SizedBox(height: 20),
    LayoutBuilder(builder: (_, c) {
      final ptr = _bmi > 0 ? ((_bmi - 15) / 25).clamp(0.0, 1.0) : 0.0;
      return Stack(clipBehavior: Clip.none, children: [
        Container(
          height: 10,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            gradient: const LinearGradient(colors: [
              Colors.blue, Color(0xFF4F772D), Colors.orange, Colors.red,
            ]),
          ),
        ),
        if (_bmi > 0)
          Positioned(
            left: (c.maxWidth * ptr - 9).clamp(0.0, c.maxWidth - 18),
            top: -5,
            child: Icon(Icons.arrow_drop_down,
                color: isDark ? Colors.white : Colors.black, size: 26),
          ),
      ]);
    }),
    const SizedBox(height: 5),
    const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text('Underweight',
          style: TextStyle(color: Colors.blue, fontSize: 9)),
      Text('Normal',
          style: TextStyle(color: Color(0xFF4F772D), fontSize: 9)),
      Text('Overweight',
          style: TextStyle(color: Colors.orange, fontSize: 9)),
      Text('Obese',
          style: TextStyle(color: Colors.red, fontSize: 9)),
    ]),
  ]));

  // ── Body composition grid ──────────────────────────────────────────────────
  Widget _compositionGrid(bool isDark) {
    final fatMass = (_weight > 0 && _leanMassKg > 0)
        ? (_weight - _leanMassKg) : 0.0;
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 12, mainAxisSpacing: 12,
      childAspectRatio: 1.6,
      children: [
        _metricTile('Weight',    _weight > 0     ? _weight.toStringAsFixed(1)     : '—', 'kg',   Icons.scale,                          Colors.blue,             isDark),
        _metricTile('Height',    _height > 0     ? _height.toStringAsFixed(0)     : '—', 'cm',   Icons.height,                         Colors.purple,           isDark),
        _metricTile('Body Fat',  _bodyFatPct > 0 ? _bodyFatPct.toStringAsFixed(1) : '—', '%',    Icons.percent,                        Colors.deepOrangeAccent, isDark),
        _metricTile('Lean Mass', _leanMassKg > 0 ? _leanMassKg.toStringAsFixed(1) : '—', 'kg',  Icons.fitness_center,                 const Color(0xFF4F772D), isDark),
        _metricTile('Fat Mass',  fatMass > 0     ? fatMass.toStringAsFixed(1)     : '—', 'kg',   Icons.opacity,                        Colors.orange,           isDark),
        _metricTile('Cal Target',_dailyCalTarget > 0 ? _dailyCalTarget.toStringAsFixed(0) : '—', 'kcal', Icons.local_fire_department_outlined, const Color(0xFF90A955), isDark),
      ],
    );
  }

  Widget _metricTile(String label, String value, String unit,
      IconData icon, Color color, bool isDark) =>
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
              color: isDark ? Colors.white10 : Colors.grey.shade100),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color, size: 18),
          const Spacer(),
          Row(crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic, children: [
            Flexible(child: Text(value,
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black),
                overflow: TextOverflow.ellipsis)),
            if (unit.isNotEmpty) ...[
              const SizedBox(width: 2),
              Text(unit, style: const TextStyle(
                  fontSize: 10, color: Colors.grey,
                  fontWeight: FontWeight.w600)),
            ],
          ]),
          Text(label, style: TextStyle(
              color: Colors.grey.shade500, fontSize: 11)),
        ]),
      );

  // ── Weekly profile update reminder ────────────────────────────────────────
  Widget _profileUpdateReminder(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF2D3E2F)
            : const Color(0xFFE8F0E6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: const Color(0xFF4F772D).withValues(alpha: 0.25)),
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFF90A955).withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.calendar_month_outlined,
              color: Color(0xFF4F772D), size: 22),
        ),
        const SizedBox(width: 14),
        const Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Update your profile weekly',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: Color(0xFF4F772D))),
          SizedBox(height: 4),
          Text(
            'Weigh yourself every week and update your weight in Profile → Edit Profile. '
            'Your meal plan and calorie targets will recalculate automatically '
            'to keep your progress on track.',
            style: TextStyle(
                color: Colors.grey, fontSize: 12, height: 1.45),
          ),
        ])),
      ]),
    );
  }

  // ── Vitals ─────────────────────────────────────────────────────────────────
  // ── Weekly lifestyle card — chart + averages ─────────────────────────────
  Widget _weeklyLifestyleCard(bool isDark) {
    final daysWithData = _weekDays.where((d) => d.hasLifestyleData).toList();
    final hasData = daysWithData.isNotEmpty;

    return _card(isDark, child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [

      // ── Average stat chips ───────────────────────────────────────────────
      if (hasData) ...[
        Row(children: [
          _avgChip(Icons.bedtime_rounded,
              '${_avgSleep.toStringAsFixed(1)}h', 'Sleep',
              _avgSleep >= 7 ? const Color(0xFF4F772D) : Colors.orange,
              isDark),
          const SizedBox(width: 8),
          _avgChip(Icons.water_drop_outlined,
              '${_avgWater.toStringAsFixed(1)}L', 'Water',
              _avgWater >= 2 ? const Color(0xFF4F772D) : Colors.orange,
              isDark),
          const SizedBox(width: 8),
          _avgChip(Icons.sentiment_neutral_outlined,
              '${_avgStress.toStringAsFixed(1)}/5', 'Stress',
              _avgStress <= 2.5 ? const Color(0xFF4F772D)
                  : _avgStress <= 3.5 ? Colors.orange : Colors.red,
              isDark),
          const SizedBox(width: 8),
          _avgChip(Icons.directions_run_outlined,
              '${_avgEffort.toStringAsFixed(1)}/5', 'Activity',
              _avgEffort >= 3 ? const Color(0xFF4F772D) : Colors.orange,
              isDark),
        ]),
        const SizedBox(height: 18),
      ],

      // ── Daily sleep chart (bar per day) ─────────────────────────────────
      Text('Sleep per day (hours)',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13,
              color: isDark ? Colors.white : Colors.black)),
      const SizedBox(height: 10),
      _lifestyleChart(
        days: _weekDays,
        getValue: (d) => d.sleepDuration,
        maxValue: 10,
        color: Colors.purpleAccent,
        goodThreshold: 7,
        unit: 'h',
        isDark: isDark,
      ),
      const SizedBox(height: 18),

      // ── Daily water chart ────────────────────────────────────────────────
      Text('Water per day (litres)',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13,
              color: isDark ? Colors.white : Colors.black)),
      const SizedBox(height: 10),
      _lifestyleChart(
        days: _weekDays,
        getValue: (d) => d.waterIntake,
        maxValue: 4,
        color: Colors.blueAccent,
        goodThreshold: 2,
        unit: 'L',
        isDark: isDark,
      ),
      const SizedBox(height: 18),

      // ── Stress & Activity side by side bars ──────────────────────────────
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Avg Stress',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12,
                  color: isDark ? Colors.white : Colors.black)),
          const SizedBox(height: 6),
          _simpleBar(
            _avgStress, 5,
            _avgStress <= 2.5 ? const Color(0xFF4F772D)
                : _avgStress <= 3.5 ? Colors.orange : Colors.red,
            '${_avgStress.toStringAsFixed(1)}/5',
            isDark,
          ),
        ])),
        const SizedBox(width: 14),
        Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Avg Activity',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12,
                  color: isDark ? Colors.white : Colors.black)),
          const SizedBox(height: 6),
          _simpleBar(
            _avgEffort, 5,
            _avgEffort >= 3 ? const Color(0xFF4F772D) : Colors.orange,
            '${_avgEffort.toStringAsFixed(1)}/5',
            isDark,
          ),
        ])),
      ]),

      if (!hasData) ...[
        const SizedBox(height: 10),
        Center(child: Text(
          'Submit your daily follow-up to see weekly lifestyle data',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey, fontSize: 12, height: 1.5),
        )),
      ],
    ]));
  }

  // ── Average chip ──────────────────────────────────────────────────────────
  Widget _avgChip(IconData icon, String value, String label,
      Color color, bool isDark) =>
      Expanded(child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(
              fontSize: 13, fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black)),
          Text(label, style: const TextStyle(
              fontSize: 9, color: Colors.grey)),
        ]),
      ));

  // ── Bar chart for a lifestyle metric across 7 days ────────────────────────
  Widget _lifestyleChart({
    required List<_DayData> days,
    required double Function(_DayData) getValue,
    required double maxValue,
    required Color color,
    required double goodThreshold,
    required String unit,
    required bool isDark,
  }) {
    final todayStr = _todayStrLocal();
    return SizedBox(
      height: 90,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: days.map((day) {
          final val      = day.hasLifestyleData ? getValue(day) : 0.0;
          final isToday  = day.date == todayStr;
          final barH     = day.hasLifestyleData
              ? (val / maxValue * 65).clamp(4.0, 65.0) : 4.0;
          final barColor = !day.hasLifestyleData
              ? Colors.grey.withValues(alpha: 0.2)
              : val >= goodThreshold ? color : Colors.orange;

          return SizedBox(
            width: 36,
            child: Column(
                mainAxisAlignment: MainAxisAlignment.end, children: [
              if (day.hasLifestyleData)
                Text('${val.toStringAsFixed(1)}',
                    style: TextStyle(fontSize: 8,
                        color: barColor, fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              AnimatedContainer(
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOut,
                height: barH,
                width: isToday ? 22 : 16,
                decoration: BoxDecoration(
                  color: barColor,
                  borderRadius: BorderRadius.circular(4),
                  border: isToday
                      ? Border.all(color: color, width: 1.5)
                      : null,
                ),
              ),
              const SizedBox(height: 4),
              Text(isToday ? 'Today' : day.dayLabel,
                  style: TextStyle(
                      fontSize: isToday ? 8 : 10,
                      color: isToday ? color : Colors.grey,
                      fontWeight: isToday
                          ? FontWeight.bold : FontWeight.normal)),
            ]),
          );
        }).toList(),
      ),
    );
  }

  // ── Simple horizontal progress bar ────────────────────────────────────────
  Widget _simpleBar(double value, double max, Color color,
      String label, bool isDark) {
    final pct = (value / max).clamp(0.0, 1.0);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: TextStyle(
          fontSize: 14, fontWeight: FontWeight.bold,
          color: isDark ? Colors.white : Colors.black)),
      const SizedBox(height: 6),
      ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: LinearProgressIndicator(
          value: pct, minHeight: 10,
          backgroundColor: color.withValues(alpha: 0.12),
          valueColor: AlwaysStoppedAnimation(color),
        ),
      ),
    ]);
  }

  Widget _vitalsCard(bool isDark) => _card(isDark, child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
      _vitalCol(Icons.bedtime_rounded,
          _sleepHours > 0 ? '${_sleepHours.toStringAsFixed(1)}h' : '—',
          'Sleep', Colors.purpleAccent, isDark),
      Container(width: 1, height: 50,
          color: isDark ? Colors.white12 : Colors.grey.shade200),
      _vitalCol(Icons.water_drop_outlined,
          _waterLiters > 0 ? '${_waterLiters.toStringAsFixed(1)}L' : '—',
          'Water', Colors.blue, isDark),
      Container(width: 1, height: 50,
          color: isDark ? Colors.white12 : Colors.grey.shade200),
      _vitalCol(Icons.monitor_heart_outlined,
          _bmi > 0 ? _bmi.toStringAsFixed(1) : '—',
          'BMI', _bmiColor, isDark),
    ],
  ));

  Widget _vitalCol(IconData icon, String value, String label,
      Color color, bool isDark) =>
      Column(children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 6),
        Text(value,
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black)),
        Text(label,
            style: const TextStyle(color: Colors.grey, fontSize: 11)),
      ]);

  Widget _card(bool isDark, {required Widget child}) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: isDark ? [] : [BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10, offset: const Offset(0, 4))],
          border: isDark ? Border.all(color: Colors.white10) : null,
        ),
        child: child,
      );
}

// ── Day data model ─────────────────────────────────────────────────────────
class _DayData {
  final String date;
  final String dayLabel;
  final bool   hasData;
  final bool   hasLifestyleData; // true only when follow-up was submitted
  final int?   score;
  final int    checkedCount;
  final double sleepDuration;
  final double waterIntake;
  final double stressLevel;
  final double effortLevel;

  const _DayData({
    required this.date,
    required this.dayLabel,
    required this.hasData,
    required this.hasLifestyleData,
    required this.score,
    required this.checkedCount,
    required this.sleepDuration,
    required this.waterIntake,
    required this.stressLevel,
    required this.effortLevel,
  });

  factory _DayData.fromJson(Map<String, dynamic> j) => _DayData(
    date:             j['date']             as String? ?? '',
    dayLabel:         j['dayLabel']         as String? ?? '',
    hasData:          j['hasData']          as bool?   ?? false,
    hasLifestyleData: j['hasLifestyleData'] as bool?   ?? false,
    score:            j['score']            as int?,
    checkedCount:     (j['checkedCount']     ?? 0) as int,
    sleepDuration:    ((j['sleepDuration']   ?? 0) as num).toDouble(),
    waterIntake:      ((j['waterIntake']     ?? 0) as num).toDouble(),
    stressLevel:      ((j['stressLevel']     ?? 0) as num).toDouble(),
    effortLevel:      ((j['physicalEffort']  ?? 0) as num).toDouble(),
  );
}