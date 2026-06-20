



// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:http/http.dart' as http;
// import 'package:provider/provider.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import 'dart:convert';
// import '../config.dart';
// import 'app_state.dart';

// class MealsTab extends StatefulWidget {
//   final VoidCallback onBackToHome;
//   const MealsTab({super.key, required this.onBackToHome});

//   @override
//   State<MealsTab> createState() => _MealsTabState();
// }

// class _MealsTabState extends State<MealsTab> {
//   bool   _isLoading = false;
//   bool   _hasError  = false;
//   String _errorMsg  = '';

//   Map<String, dynamic> _plan       = {};
//   final Set<String>    _checkedKeys = {};

//   // Local intake mirrors — synced from server and pushed to AppState
//   double _caloriesEaten = 0;
//   double _proteinEaten  = 0;
//   double _carbsEaten    = 0;
//   double _fatEaten      = 0;

//   // ── Date helper ────────────────────────────────────────────────────────────
//   String _todayStr() {
//     final n = DateTime.now();
//     return '${n.year}-${n.month.toString().padLeft(2, "0")}-${n.day.toString().padLeft(2, "0")}';
//   }

//   int _lastPlanVersion = 0;

//   @override
//   void initState() {
//     super.initState();
//     _init();
//   }

//   @override
//   void didChangeDependencies() {
//     super.didChangeDependencies();
//     final appState = context.read<AppState>();
//     // Reload if plan was changed externally (e.g. profile edit reset it)
//     if (appState.planVersion != _lastPlanVersion) {
//       _lastPlanVersion = appState.planVersion;
//       if (!_isLoading) _init();
//     }
//   }

//   // ── INIT: load cached plan for today, restore today's checks ──────────────
//   Future<void> _init() async {
//     setState(() { _isLoading = true; _hasError = false; });

//     final prefs  = await SharedPreferences.getInstance();
//     final userId = prefs.getString('userId') ?? '';

//     if (userId.isEmpty) {
//       setState(() {
//         _isLoading = false; _hasError = true;
//         _errorMsg  = 'User session not found. Please log in again.';
//       });
//       return;
//     }

//     final cached   = prefs.getString('cachedMealPlan')     ?? '';
//     final planDate = prefs.getString('cachedMealPlanDate') ?? '';
//     final today    = _todayStr();

//     if (cached.isEmpty || planDate != today) {
//       // No plan for today — clear stale cache and show empty view
//       await prefs.remove('cachedMealPlan');
//       await prefs.remove('cachedMealPlanDate');
//       if (mounted) setState(() => _isLoading = false);
//       return;
//     }

//     // Plan is for today — load it
//     final plan = jsonDecode(cached) as Map<String, dynamic>;

//     // Restore today's checked state from server (BEFORE setting state)
//     await _fetchAndRestoreIntake(userId);

//     if (mounted) setState(() { _plan = plan; _isLoading = false; });
//   }

//   // ── Fetch today's intake from server and restore checks ───────────────────
//   Future<void> _fetchAndRestoreIntake(String userId) async {
//     try {
//       final res = await http.get(
//         Uri.parse('${AppConfig.baseUrl}/daily/today/$userId'),
//       ).timeout(const Duration(seconds: 8));

//       if (!mounted || res.statusCode != 200) return;
//       final data    = jsonDecode(res.body) as Map<String, dynamic>;
//       final checked = (data['checkedFoods'] as List<dynamic>?) ?? [];

//       final keys = checked
//           .map((f) => f['name'] as String? ?? '')
//           .where((k) => k.contains('_'))
//           .toSet();

//       final cal  = (data['caloriesEaten'] ?? 0).toDouble();
//       final prot = (data['proteinEaten']  ?? 0).toDouble();
//       final carb = (data['carbsEaten']    ?? 0).toDouble();
//       final fat  = (data['fatEaten']      ?? 0).toDouble();

//       // Update local state
//       _checkedKeys
//         ..clear()
//         ..addAll(keys);
//       _caloriesEaten = cal;
//       _proteinEaten  = prot;
//       _carbsEaten    = carb;
//       _fatEaten      = fat;

//       // Push to AppState so home/progress tabs update immediately
//       if (mounted) {
//         context.read<AppState>().updateIntake(
//           calories: cal, protein: prot, carbs: carb, fat: fat,
//         );
//       }
//     } catch (_) {}
//   }

//   // ── PULL TO REFRESH on plan view: reload state, do NOT regenerate plan ─────
//   Future<void> _onRefresh() async {
//     final prefs  = await SharedPreferences.getInstance();
//     final userId = prefs.getString('userId') ?? '';
//     if (userId.isEmpty) return;
//     await _fetchAndRestoreIntake(userId);
//     if (mounted) setState(() {}); // redraw with updated checks
//   }

//   // ── GENERATE PLAN: calls AI, saves to server + prefs ─────────────────────
//   Future<void> _generatePlan() async {
//     setState(() { _isLoading = true; _hasError = false; });

//     // Clear everything
//     _plan         = {};
//     _checkedKeys.clear();
//     _caloriesEaten = 0;
//     _proteinEaten  = 0;
//     _carbsEaten    = 0;
//     _fatEaten      = 0;
//     if (mounted) context.read<AppState>().resetIntake();

//     final prefs  = await SharedPreferences.getInstance();
//     final userId = prefs.getString('userId') ?? '';

//     if (userId.isEmpty) {
//       setState(() {
//         _isLoading = false; _hasError = true;
//         _errorMsg  = 'User session not found. Please log in again.';
//       });
//       return;
//     }

//     try {
//       final goal       = prefs.getString('fitnessGoal')   ?? 'maintain_weight';
//       final dailyCal   = prefs.getDouble('dailyCalories') ?? 2000.0;
//       final bmr        = prefs.getDouble('bmr')           ?? 1500.0;
//       final leanMass   = prefs.getDouble('leanMassKg')    ?? 0.0;
//       final bodyFat    = prefs.getDouble('bodyFatPct')    ?? 0.0;
//       final gender     = prefs.getString('gender')        ?? 'male';
//       final diseaseIds = prefs.getStringList('diseaseIds') ?? [];

//       final now       = DateTime.now();
//       final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays;
//       final userHash  = userId.codeUnits.fold(0, (a, b) => a + b) % 1000;
//       final seed      = (dayOfYear * 31 + userHash) % 100000;

//       final aiRes = await http.post(
//         Uri.parse('${AppConfig.aiBaseUrl}/meal-plan/generate'),
//         headers: {'Content-Type': 'application/json'},
//         body: jsonEncode({
//           'daily_calories': dailyCal, 'bmr': bmr,
//           'lean_mass_kg': leanMass, 'body_fat_pct': bodyFat,
//           'gender': gender, 'goal': goal,
//           'disease_ids': diseaseIds, 'seed': seed,
//         }),
//       ).timeout(const Duration(seconds: 25));

//       if (!mounted) return;

//       if (aiRes.statusCode != 200) {
//         setState(() {
//           _isLoading = false; _hasError = true;
//           _errorMsg  = 'AI server error. Make sure the Python server is running.';
//         });
//         return;
//       }

//       final plan    = jsonDecode(aiRes.body) as Map<String, dynamic>;
//       final today   = _todayStr();

//       await prefs.setString('cachedMealPlan',     aiRes.body);
//       await prefs.setString('cachedMealPlanDate', today);

//       // Save to MongoDB (fire and forget)
//       http.post(
//         Uri.parse('${AppConfig.baseUrl}/meal-plan/$userId'),
//         headers: {'Content-Type': 'application/json'},
//         body: jsonEncode({'plan': plan, 'seed': seed, 'forceNew': false}),
//       ).timeout(const Duration(seconds: 10))
//           .catchError((e) => http.Response('', 500));

//       if (!mounted) return;
//       setState(() { _plan = plan; _isLoading = false; });

//       // Notify home and progress tabs that the plan changed
//       if (mounted) context.read<AppState>().triggerPlanChange();

//     } catch (e) {
//       if (!mounted) return;
//       setState(() {
//         _isLoading = false; _hasError = true;
//         _errorMsg  = 'Connection failed. Check that both servers are running.';
//       });
//     }
//   }

//   // ── Toggle food checked/unchecked ─────────────────────────────────────────
//   Future<void> _toggleFood(String key, Map<String, dynamic> food,
//       String mealName) async {
//     HapticFeedback.lightImpact();

//     final nowChecked = !_checkedKeys.contains(key);
//     setState(() {
//       if (nowChecked) { _checkedKeys.add(key); }
//       else            { _checkedKeys.remove(key); }
//     });

//     final prefs  = await SharedPreferences.getInstance();
//     final userId = prefs.getString('userId') ?? '';
//     if (userId.isEmpty) return;

//     // Build full checked list
//     final checkedFoods = <Map<String, dynamic>>[];
//     final meals = (_plan['meals'] as List<dynamic>?) ?? [];
//     for (int mi = 0; mi < meals.length; mi++) {
//       final mealFoods = (meals[mi]['foods'] as List<dynamic>?) ?? [];
//       final mName     = meals[mi]['meal_name'] as String? ?? '';
//       for (int fi = 0; fi < mealFoods.length; fi++) {
//         if (_checkedKeys.contains('${mi}_$fi')) {
//           final f = mealFoods[fi] as Map<String, dynamic>;
//           checkedFoods.add({
//             'name':            '${mi}_$fi',
//             'display_name':    f['display_name']    ?? '',
//             'meal_name':       mName,
//             'calories':        f['calories']        ?? 0,
//             'protein_g':       f['protein_g']       ?? 0,
//             'carbohydrates_g': f['carbohydrates_g'] ?? 0,
//             'fats_g':          f['fats_g']          ?? 0,
//           });
//         }
//       }
//     }

//     // Plan targets for commitment score
//     final dt = (_plan['daily_totals'] as Map<String, dynamic>?) ?? {};
//     final planTargets = {
//       'calories':  ((dt['calories']        ?? 0) as num).toDouble(),
//       'protein_g': ((dt['protein_g']       ?? 0) as num).toDouble(),
//       'carbs_g':   ((dt['carbohydrates_g'] ?? 0) as num).toDouble(),
//       'fat_g':     ((dt['fats_g']          ?? 0) as num).toDouble(),
//     };

//     try {
//       final res = await http.patch(
//         Uri.parse('${AppConfig.baseUrl}/daily/intake/$userId'),
//         headers: {'Content-Type': 'application/json'},
//         body: jsonEncode({
//           'checkedFoods': checkedFoods,
//           'planTargets':  planTargets,
//         }),
//       ).timeout(const Duration(seconds: 8));

//       if (!mounted) return;
//       if (res.statusCode == 200) {
//         final data = jsonDecode(res.body) as Map<String, dynamic>;
//         final cal  = (data['caloriesEaten'] ?? 0).toDouble();
//         final prot = (data['proteinEaten']  ?? 0).toDouble();
//         final carb = (data['carbsEaten']    ?? 0).toDouble();
//         final fat  = (data['fatEaten']      ?? 0).toDouble();

//         setState(() {
//           _caloriesEaten = cal;
//           _proteinEaten  = prot;
//           _carbsEaten    = carb;
//           _fatEaten      = fat;
//         });

//         // Push to AppState → home/progress tabs update immediately
//         if (mounted) {
//           context.read<AppState>().updateIntake(
//             calories: cal, protein: prot, carbs: carb, fat: fat,
//           );
//         }
//       }
//     } catch (_) {}
//   }

//   // ── Swap ──────────────────────────────────────────────────────────────────
//   Future<void> _openSwap({
//     required Map<String, dynamic> food,
//     required Map<String, dynamic> meal,
//     required int mealIndex,
//     required int foodIndex,
//   }) async {
//     final prefs          = await SharedPreferences.getInstance();
//     final diseaseIds     = prefs.getStringList('diseaseIds') ?? [];
//     final goal           = prefs.getString('fitnessGoal')   ?? 'maintain_weight';
//     final gender         = prefs.getString('gender')        ?? 'male';
//     final bodyFat        = prefs.getDouble('bodyFatPct')    ?? 0.0;
//     final mealThresholds = (_plan['meta']?['meal_thresholds']
//         as Map<String, dynamic>?) ?? {};

//     final foods       = (meal['foods'] as List<dynamic>? ?? []);
//     final otherTotals = <String, double>{
//       'carbohydrates_g': 0, 'sugars_g': 0,
//       'sodium_mg': 0, 'fats_g': 0, 'calories': 0, 'protein_g': 0,
//     };
//     for (int i = 0; i < foods.length; i++) {
//       if (i == foodIndex) continue;
//       final f = foods[i] as Map<String, dynamic>;
//       otherTotals['carbohydrates_g'] = otherTotals['carbohydrates_g']! + ((f['carbohydrates_g'] ?? 0) as num).toDouble();
//       otherTotals['sugars_g']        = otherTotals['sugars_g']!        + ((f['sugars_g']        ?? 0) as num).toDouble();
//       otherTotals['sodium_mg']       = otherTotals['sodium_mg']!       + ((f['sodium_mg']       ?? 0) as num).toDouble();
//       otherTotals['fats_g']          = otherTotals['fats_g']!          + ((f['fats_g']          ?? 0) as num).toDouble();
//       otherTotals['calories']        = otherTotals['calories']!        + ((f['calories']        ?? 0) as num).toDouble();
//       otherTotals['protein_g']       = otherTotals['protein_g']!       + ((f['protein_g']       ?? 0) as num).toDouble();
//     }

//     if (!mounted) return;
//     showModalBottomSheet(
//       context: context,
//       isScrollControlled: true,
//       backgroundColor: Colors.transparent,
//       builder: (_) => _SwapSheet(
//         food: food, meal: meal,
//         diseaseIds: diseaseIds, goal: goal,
//         gender: gender, bodyFatPct: bodyFat,
//         otherTotals: otherTotals, mealThresholds: mealThresholds,
//         onSwapConfirmed: (alt) => _applySwap(
//           mealIndex: mealIndex, foodIndex: foodIndex, newFood: alt,
//         ),
//       ),
//     );
//   }

//   Future<void> _applySwap({
//     required int mealIndex,
//     required int foodIndex,
//     required Map<String, dynamic> newFood,
//   }) async {
//     final key = '${mealIndex}_$foodIndex';
//     if (_checkedKeys.contains(key)) _checkedKeys.remove(key);

//     setState(() {
//       final meals = (_plan['meals'] as List<dynamic>);
//       final foods = (meals[mealIndex]['foods'] as List<dynamic>);
//       foods[foodIndex] = {
//         'name':            newFood['name']            ?? '',
//         'display_name':    newFood['display_name']    ?? '',
//         'serving_g':       newFood['serving_g']       ?? 0,
//         'serving_label':   newFood['serving_label']   ?? '',
//         'calories':        newFood['calories']        ?? 0,
//         'protein_g':       newFood['protein_g']       ?? 0,
//         'carbohydrates_g': newFood['carbohydrates_g'] ?? 0,
//         'fats_g':          newFood['fats_g']          ?? 0,
//         'fiber_g':         newFood['fiber_g']         ?? 0,
//         'sugars_g':        newFood['sugars_g']        ?? 0,
//         'sodium_mg':       newFood['sodium_mg']       ?? 0,
//       };
//       double cal=0, prot=0, carb=0, fat=0, fiber=0, sugar=0, sodium=0;
//       for (final f in foods) {
//         cal    += ((f['calories']        ?? 0) as num).toDouble();
//         prot   += ((f['protein_g']       ?? 0) as num).toDouble();
//         carb   += ((f['carbohydrates_g'] ?? 0) as num).toDouble();
//         fat    += ((f['fats_g']          ?? 0) as num).toDouble();
//         fiber  += ((f['fiber_g']         ?? 0) as num).toDouble();
//         sugar  += ((f['sugars_g']        ?? 0) as num).toDouble();
//         sodium += ((f['sodium_mg']       ?? 0) as num).toDouble();
//       }
//       meals[mealIndex]['totals'] = {
//         'calories':        double.parse(cal.toStringAsFixed(1)),
//         'protein_g':       double.parse(prot.toStringAsFixed(1)),
//         'carbohydrates_g': double.parse(carb.toStringAsFixed(1)),
//         'fats_g':          double.parse(fat.toStringAsFixed(1)),
//         'fiber_g':         double.parse(fiber.toStringAsFixed(1)),
//         'sugars_g':        double.parse(sugar.toStringAsFixed(1)),
//         'sodium_mg':       double.parse(sodium.toStringAsFixed(1)),
//       };
//       double dcal=0, dprot=0, dcarb=0, dfat=0;
//       for (final m in meals) {
//         dcal  += ((m['totals']?['calories']        ?? 0) as num).toDouble();
//         dprot += ((m['totals']?['protein_g']       ?? 0) as num).toDouble();
//         dcarb += ((m['totals']?['carbohydrates_g'] ?? 0) as num).toDouble();
//         dfat  += ((m['totals']?['fats_g']          ?? 0) as num).toDouble();
//       }
//       _plan['daily_totals'] = {
//         'calories':        double.parse(dcal.toStringAsFixed(1)),
//         'protein_g':       double.parse(dprot.toStringAsFixed(1)),
//         'carbohydrates_g': double.parse(dcarb.toStringAsFixed(1)),
//         'fats_g':          double.parse(dfat.toStringAsFixed(1)),
//       };
//     });

//     final prefs  = await SharedPreferences.getInstance();
//     final userId = prefs.getString('userId') ?? '';
//     await prefs.setString('cachedMealPlan', jsonEncode(_plan));
//     if (userId.isNotEmpty) {
//       http.post(
//         Uri.parse('${AppConfig.baseUrl}/meal-plan/$userId'),
//         headers: {'Content-Type': 'application/json'},
//         body: jsonEncode({'plan': _plan, 'seed': 0, 'forceNew': false}),
//       ).timeout(const Duration(seconds: 8))
//           .catchError((e) => http.Response('', 500));
//     }
//     // Notify home tab that plan totals changed
//     if (mounted) context.read<AppState>().triggerPlanChange();
//   }

//   void _showBreakdown(Map<String, dynamic> meal, bool isDark) {
//     showModalBottomSheet(
//       context: context,
//       isScrollControlled: true,
//       backgroundColor: Colors.transparent,
//       builder: (_) => _BreakdownSheet(meal: meal, isDark: isDark),
//     );
//   }

//   List<dynamic> get _meals  => (_plan['meals']        as List<dynamic>?)         ?? [];
//   Map<String, dynamic> get _daily => (_plan['daily_totals'] as Map<String, dynamic>?) ?? {};
//   double get _dailyTarget   => (_daily['calories']    ?? 0).toDouble();

//   // ── Build ──────────────────────────────────────────────────────────────────
//   @override
//   Widget build(BuildContext context) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;

//     return Scaffold(
//       backgroundColor: Theme.of(context).scaffoldBackgroundColor,
//       appBar: AppBar(
//         backgroundColor: Theme.of(context).scaffoldBackgroundColor,
//         elevation: 0, centerTitle: true,
//         leading: IconButton(
//           icon: Icon(Icons.arrow_back_ios_new,
//               color: isDark ? Colors.white : Colors.black, size: 20),
//           onPressed: widget.onBackToHome,
//         ),
//         title: Text('Nutrigen Meals',
//             style: TextStyle(
//                 color: isDark ? Colors.white : Colors.black,
//                 fontWeight: FontWeight.bold)),
//       ),
//       body: _isLoading
//           ? _loadingView(isDark)
//           : _hasError
//               ? _errorView(isDark)
//               : _meals.isEmpty
//                   ? RefreshIndicator(
//                       onRefresh: _generatePlan, // empty view: pull = generate
//                       color: const Color(0xFF90A955),
//                       child: _emptyView(isDark),
//                     )
//                   : RefreshIndicator(
//                       onRefresh: _onRefresh,    // plan view: pull = reload state only
//                       color: const Color(0xFF90A955),
//                       child: _planView(isDark),
//                     ),
//     );
//   }

//   Widget _loadingView(bool isDark) => Center(
//         child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
//           CircularProgressIndicator(
//               color: isDark ? Colors.white : Colors.black, strokeWidth: 3),
//           const SizedBox(height: 24),
//           Text('Generating your personalised plan…',
//               style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold,
//                   color: isDark ? Colors.white : Colors.black)),
//           const SizedBox(height: 6),
//           const Text('Analysing your goals and health conditions',
//               style: TextStyle(color: Colors.grey, fontSize: 13)),
//         ]),
//       );

//   Widget _errorView(bool isDark) => Center(
//         child: Padding(
//           padding: const EdgeInsets.symmetric(horizontal: 30),
//           child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
//             const Icon(Icons.cloud_off_rounded, size: 64, color: Colors.grey),
//             const SizedBox(height: 20),
//             Text(_errorMsg, textAlign: TextAlign.center,
//                 style: const TextStyle(color: Colors.grey, fontSize: 14)),
//             const SizedBox(height: 30),
//             SizedBox(
//               width: double.infinity, height: 52,
//               child: ElevatedButton(
//                 onPressed: _generatePlan,
//                 style: ElevatedButton.styleFrom(
//                     backgroundColor: isDark ? Colors.white : Colors.black,
//                     shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(14))),
//                 child: Text('Try Again',
//                     style: TextStyle(color: isDark ? Colors.black : Colors.white,
//                         fontWeight: FontWeight.bold)),
//               ),
//             ),
//           ]),
//         ),
//       );

//   Widget _emptyView(bool isDark) => SingleChildScrollView(
//         physics: const AlwaysScrollableScrollPhysics(),
//         child: SizedBox(
//           height: 650,
//           child: Center(child: Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 30),
//             child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
//               Container(
//                 padding: const EdgeInsets.all(28),
//                 decoration: BoxDecoration(
//                   color: isDark
//                       ? Colors.white.withValues(alpha: 0.05)
//                       : const Color(0xFFF8F9FD),
//                   shape: BoxShape.circle,
//                 ),
//                 child: Icon(Icons.restaurant_menu_rounded,
//                     size: 80, color: isDark ? Colors.white : Colors.black),
//               ),
//               const SizedBox(height: 28),
//               Text('No active diet plan',
//                   style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold,
//                       color: isDark ? Colors.white : Colors.black)),
//               const SizedBox(height: 10),
//               const Text(
//                 'Your plan was cleared after updating your profile.\n'
//                 'Generate a new one based on your updated goals.',
//                 textAlign: TextAlign.center,
//                 style: TextStyle(color: Colors.grey, fontSize: 14, height: 1.5),
//               ),
//               const SizedBox(height: 12),
//               const Text(
//                 'Pull down to refresh or tap the button below.',
//                 textAlign: TextAlign.center,
//                 style: TextStyle(color: Color(0xFF90A955), fontSize: 13,
//                     fontWeight: FontWeight.w500),
//               ),
//               const SizedBox(height: 36),
//               SizedBox(
//                 width: double.infinity, height: 56,
//                 child: ElevatedButton(
//                   onPressed: _generatePlan,
//                   style: ElevatedButton.styleFrom(
//                       backgroundColor: isDark ? Colors.white : Colors.black,
//                       elevation: 0,
//                       shape: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(14))),
//                   child: Text('Generate My Diet Plan',
//                       style: TextStyle(
//                           color: isDark ? Colors.black : Colors.white,
//                           fontSize: 16, fontWeight: FontWeight.bold)),
//                 ),
//               ),
//             ]),
//           )),
//         ),
//       );

//   Widget _planView(bool isDark) => SingleChildScrollView(
//         physics: const AlwaysScrollableScrollPhysics(),
//         padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
//         child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//           _intakeCard(isDark),
//           const SizedBox(height: 12),
//           _plannedCard(isDark),
//           const SizedBox(height: 16),
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
//             decoration: BoxDecoration(
//               color: const Color(0xFF90A955).withValues(alpha: 0.08),
//               borderRadius: BorderRadius.circular(12),
//               border: Border.all(
//                   color: const Color(0xFF90A955).withValues(alpha: 0.2)),
//             ),
//             child: const Row(children: [
//               Icon(Icons.touch_app_outlined, color: Color(0xFF4F772D), size: 16),
//               SizedBox(width: 8),
//               Expanded(child: Text(
//                 'Tap a food row to mark it as eaten · Pull down to sync',
//                 style: TextStyle(fontSize: 12, color: Color(0xFF4F772D),
//                     fontWeight: FontWeight.w500),
//               )),
//             ]),
//           ),
//           const SizedBox(height: 20),
//           Text('Your Meals Today',
//               style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold,
//                   color: isDark ? Colors.white : const Color(0xFF2D3142))),
//           const SizedBox(height: 14),
//           ...List.generate(_meals.length, (i) => _mealCard(_meals[i], i, isDark)),
//           if ((_plan['disease_info']?['warnings'] as List?)?.isNotEmpty ?? false)
//             _warningsCard(isDark),
//           const SizedBox(height: 30),
//         ]),
//       );

//   // ── Intake card ────────────────────────────────────────────────────────────
//   Widget _intakeCard(bool isDark) {
//     final target    = _dailyTarget > 0 ? _dailyTarget : 2000.0;
//     final pct       = (_caloriesEaten / target).clamp(0.0, 1.0);
//     final over      = _caloriesEaten > target;
//     final barColor  = over ? Colors.red : const Color(0xFF90A955);
//     final remaining = (target - _caloriesEaten).clamp(0.0, double.infinity);

//     return Container(
//       padding: const EdgeInsets.all(18),
//       decoration: BoxDecoration(
//         color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
//         borderRadius: BorderRadius.circular(20),
//         boxShadow: isDark ? [] : [BoxShadow(
//             color: Colors.black.withValues(alpha: 0.04),
//             blurRadius: 10, offset: const Offset(0, 4))],
//       ),
//       child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//         Row(children: [
//           const Icon(Icons.check_circle_outline,
//               color: Color(0xFF90A955), size: 18),
//           const SizedBox(width: 8),
//           Text("Today's Intake",
//               style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14,
//                   color: isDark ? Colors.white : Colors.black)),
//           const Spacer(),
//           Text(
//             over
//                 ? 'Over by ${(_caloriesEaten - target).toStringAsFixed(0)} kcal'
//                 : '${remaining.toStringAsFixed(0)} kcal remaining',
//             style: TextStyle(fontSize: 11, color: barColor,
//                 fontWeight: FontWeight.w600),
//           ),
//         ]),
//         const SizedBox(height: 12),
//         ClipRRect(
//           borderRadius: BorderRadius.circular(8),
//           child: LinearProgressIndicator(
//             value: pct, minHeight: 10,
//             backgroundColor: isDark ? Colors.white12 : Colors.grey.shade100,
//             valueColor: AlwaysStoppedAnimation(barColor),
//           ),
//         ),
//         const SizedBox(height: 10),
//         Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
//           RichText(text: TextSpan(children: [
//             TextSpan(
//               text: _caloriesEaten.toStringAsFixed(0),
//               style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold,
//                   color: barColor),
//             ),
//             TextSpan(
//               text: ' / ${target.toStringAsFixed(0)} kcal',
//               style: TextStyle(fontSize: 13, color: Colors.grey,
//                   fontFamily: DefaultTextStyle.of(context).style.fontFamily),
//             ),
//           ])),
//           Text('${(pct * 100).toStringAsFixed(0)}%',
//               style: TextStyle(fontSize: 13, color: barColor,
//                   fontWeight: FontWeight.bold)),
//         ]),
//         const SizedBox(height: 10),
//         Row(children: [
//           _pill('P', _proteinEaten, Colors.blueAccent),
//           const SizedBox(width: 8),
//           _pill('C', _carbsEaten,   Colors.orangeAccent),
//           const SizedBox(width: 8),
//           _pill('F', _fatEaten,     Colors.pinkAccent),
//         ]),
//       ]),
//     );
//   }

//   Widget _pill(String label, double val, Color color) => Container(
//         padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
//         decoration: BoxDecoration(
//           color: color.withValues(alpha: 0.10),
//           borderRadius: BorderRadius.circular(8),
//         ),
//         child: Text('$label ${val.toStringAsFixed(0)}g',
//             style: TextStyle(fontSize: 11, color: color,
//                 fontWeight: FontWeight.w600)),
//       );

//   Widget _plannedCard(bool isDark) {
//     final cal  = (_daily['calories']        ?? 0).toDouble();
//     final prot = (_daily['protein_g']       ?? 0).toDouble();
//     final carb = (_daily['carbohydrates_g'] ?? 0).toDouble();
//     final fat  = (_daily['fats_g']          ?? 0).toDouble();
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
//       decoration: BoxDecoration(
//         color: isDark ? const Color(0xFF2D3E2F) : const Color(0xFFE8F0E6),
//         borderRadius: BorderRadius.circular(14),
//         border: Border.all(color: const Color(0xFF4F772D).withValues(alpha: 0.2)),
//       ),
//       child: Row(children: [
//         const Icon(Icons.eco_rounded, color: Color(0xFF90A955), size: 16),
//         const SizedBox(width: 8),
//         Text('Plan total:',
//             style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
//                 color: isDark ? Colors.white70 : Colors.black54)),
//         const SizedBox(width: 8),
//         Text('${cal.toStringAsFixed(0)} kcal',
//             style: const TextStyle(fontSize: 12,
//                 color: Color(0xFF4F772D), fontWeight: FontWeight.bold)),
//         const Spacer(),
//         Text('P${prot.toStringAsFixed(0)}·C${carb.toStringAsFixed(0)}·F${fat.toStringAsFixed(0)}g',
//             style: const TextStyle(fontSize: 11, color: Colors.grey)),
//       ]),
//     );
//   }

//   Widget _mealCard(dynamic meal, int mealIdx, bool isDark) {
//     final mealName    = meal['meal_name']  as String? ?? '';
//     final totals      = meal['totals']     as Map<String, dynamic>? ?? {};
//     final foods       = meal['foods']      as List<dynamic>? ?? [];
//     final mealCal     = (totals['calories']        ?? 0).toDouble();
//     final mealProt    = (totals['protein_g']       ?? 0).toDouble();
//     final mealCarb    = (totals['carbohydrates_g'] ?? 0).toDouble();
//     final mealFat     = (totals['fats_g']          ?? 0).toDouble();
//     final checkedCount = List.generate(foods.length, (fi) => '${mealIdx}_$fi')
//         .where((k) => _checkedKeys.contains(k)).length;
//     final allDone = checkedCount == foods.length && foods.isNotEmpty;

//     return Container(
//       margin: const EdgeInsets.only(bottom: 16),
//       decoration: BoxDecoration(
//         color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
//         borderRadius: BorderRadius.circular(20),
//         border: allDone ? Border.all(
//             color: const Color(0xFF90A955).withValues(alpha: 0.6),
//             width: 1.5) : null,
//         boxShadow: isDark ? [] : [BoxShadow(
//             color: Colors.black.withValues(alpha: 0.04),
//             blurRadius: 10, offset: const Offset(0, 4))],
//       ),
//       child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//         Padding(
//           padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
//           child: Row(children: [
//             Container(
//               padding: const EdgeInsets.all(8),
//               decoration: BoxDecoration(
//                 color: allDone
//                     ? const Color(0xFF90A955).withValues(alpha: 0.2)
//                     : const Color(0xFF90A955).withValues(alpha: 0.10),
//                 borderRadius: BorderRadius.circular(10),
//               ),
//               child: Icon(_mealIcon(mealName),
//                   color: const Color(0xFF4F772D), size: 18),
//             ),
//             const SizedBox(width: 12),
//             Expanded(child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start, children: [
//               Text(mealName, style: TextStyle(fontWeight: FontWeight.bold,
//                   fontSize: 15,
//                   color: isDark ? Colors.white : Colors.black)),
//               if (checkedCount > 0 && !allDone)
//                 Text('$checkedCount of ${foods.length} eaten',
//                     style: const TextStyle(
//                         fontSize: 11, color: Color(0xFF90A955))),
//               if (allDone)
//                 const Text('All eaten ✓', style: TextStyle(
//                     fontSize: 11, color: Color(0xFF90A955),
//                     fontWeight: FontWeight.w600)),
//             ])),
//             Text('${mealCal.toStringAsFixed(0)} kcal',
//                 style: const TextStyle(color: Color(0xFF90A955),
//                     fontWeight: FontWeight.bold, fontSize: 13)),
//             const SizedBox(width: 8),
//             GestureDetector(
//               onTap: () => _showBreakdown(meal as Map<String, dynamic>, isDark),
//               child: Container(
//                 padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
//                 decoration: BoxDecoration(
//                   color: Colors.blueAccent.withValues(alpha: 0.08),
//                   borderRadius: BorderRadius.circular(8),
//                   border: Border.all(
//                       color: Colors.blueAccent.withValues(alpha: 0.3)),
//                 ),
//                 child: const Text('Breakdown',
//                     style: TextStyle(fontSize: 10, color: Colors.blueAccent,
//                         fontWeight: FontWeight.w600)),
//               ),
//             ),
//           ]),
//         ),
//         Divider(height: 1,
//             color: isDark ? Colors.white10 : Colors.grey.shade100),
//         ...List.generate(foods.length, (fi) =>
//             _foodRow(foods[fi], mealIdx, fi,
//                 meal as Map<String, dynamic>, mealName, isDark)),
//         Padding(
//           padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
//           child: Row(children: [
//             _macroChip('P', mealProt, Colors.blueAccent,   isDark),
//             const SizedBox(width: 6),
//             _macroChip('C', mealCarb, Colors.orangeAccent, isDark),
//             const SizedBox(width: 6),
//             _macroChip('F', mealFat,  Colors.pinkAccent,   isDark),
//           ]),
//         ),
//       ]),
//     );
//   }

//   Widget _foodRow(dynamic food, int mealIdx, int foodIdx,
//       Map<String, dynamic> meal, String mealName, bool isDark) {
//     final key     = '${mealIdx}_$foodIdx';
//     final checked = _checkedKeys.contains(key);
//     final name    = food['display_name'] as String? ?? '';
//     final serving = food['serving_label'] as String?
//         ?? '${food['serving_g'] ?? ''}g';
//     final cal     = ((food['calories'] ?? 0) as num).toDouble();

//     return InkWell(
//       onTap: () => _toggleFood(key, food as Map<String, dynamic>, mealName),
//       child: Padding(
//         padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
//         child: Row(children: [
//           AnimatedContainer(
//             duration: const Duration(milliseconds: 200),
//             width: 18, height: 18,
//             decoration: BoxDecoration(
//               shape: BoxShape.circle,
//               color: checked ? const Color(0xFF90A955) : Colors.transparent,
//               border: Border.all(
//                 color: checked
//                     ? const Color(0xFF90A955)
//                     : (isDark ? Colors.white30 : Colors.grey.shade300),
//                 width: 1.5,
//               ),
//             ),
//             child: checked
//                 ? const Icon(Icons.check, color: Colors.white, size: 11)
//                 : null,
//           ),
//           const SizedBox(width: 12),
//           Expanded(child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start, children: [
//             Text(name, style: TextStyle(
//                 fontSize: 13, fontWeight: FontWeight.w500,
//                 color: checked
//                     ? Colors.grey
//                     : (isDark ? Colors.white : Colors.black87),
//                 decoration: checked ? TextDecoration.lineThrough : null,
//                 decorationColor: Colors.grey)),
//             Text(serving, style: TextStyle(fontSize: 11,
//                 color: isDark ? Colors.white38 : Colors.grey.shade400)),
//           ])),
//           Text('${cal.toStringAsFixed(0)} kcal',
//               style: TextStyle(fontSize: 12,
//                   color: checked ? Colors.grey.shade400 : Colors.grey,
//                   fontWeight: FontWeight.w500)),
//           const SizedBox(width: 10),
//           GestureDetector(
//             onTap: () => _openSwap(
//               food: food as Map<String, dynamic>,
//               meal: meal, mealIndex: mealIdx, foodIndex: foodIdx,
//             ),
//             child: Container(
//               padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//               decoration: BoxDecoration(
//                 color: const Color(0xFF4F772D).withValues(alpha: 0.08),
//                 borderRadius: BorderRadius.circular(7),
//                 border: Border.all(
//                     color: const Color(0xFF90A955).withValues(alpha: 0.35)),
//               ),
//               child: const Row(mainAxisSize: MainAxisSize.min, children: [
//                 Icon(Icons.swap_horiz_rounded,
//                     size: 12, color: Color(0xFF4F772D)),
//                 SizedBox(width: 3),
//                 Text('Swap', style: TextStyle(fontSize: 10,
//                     color: Color(0xFF4F772D), fontWeight: FontWeight.w600)),
//               ]),
//             ),
//           ),
//         ]),
//       ),
//     );
//   }

//   Widget _macroChip(String label, double val, Color color, bool isDark) =>
//       Container(
//         padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
//         decoration: BoxDecoration(
//           color: color.withValues(alpha: 0.09),
//           borderRadius: BorderRadius.circular(16),
//         ),
//         child: Text('$label ${val.toStringAsFixed(0)}g',
//             style: TextStyle(fontSize: 10, color: color,
//                 fontWeight: FontWeight.w600)),
//       );

//   Widget _warningsCard(bool isDark) {
//     final warnings =
//         (_plan['disease_info']?['warnings'] as List?)?.cast<String>() ?? [];
//     return Container(
//       margin: const EdgeInsets.only(top: 8, bottom: 16),
//       padding: const EdgeInsets.all(14),
//       decoration: BoxDecoration(
//         color: Colors.orange.withValues(alpha: 0.07),
//         borderRadius: BorderRadius.circular(14),
//         border: Border.all(color: Colors.orange.withValues(alpha: 0.22)),
//       ),
//       child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//         const Row(children: [
//           Icon(Icons.health_and_safety_outlined,
//               color: Colors.orange, size: 16),
//           SizedBox(width: 8),
//           Text('Medical Notes', style: TextStyle(color: Colors.orange,
//               fontWeight: FontWeight.bold, fontSize: 13)),
//         ]),
//         const SizedBox(height: 8),
//         ...warnings.map((w) => Padding(
//           padding: const EdgeInsets.only(bottom: 5),
//           child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
//             const Text('• ', style: TextStyle(color: Colors.orange, fontSize: 12)),
//             Expanded(child: Text(w, style: TextStyle(fontSize: 12,
//                 color: isDark ? Colors.orange.shade200 : Colors.orange.shade900,
//                 height: 1.4))),
//           ]),
//         )),
//       ]),
//     );
//   }

//   IconData _mealIcon(String n) {
//     final s = n.toLowerCase();
//     if (s.contains('breakfast')) return Icons.free_breakfast_outlined;
//     if (s.contains('lunch'))     return Icons.lunch_dining_outlined;
//     if (s.contains('dinner'))    return Icons.dinner_dining_outlined;
//     if (s.contains('snack'))     return Icons.apple_outlined;
//     if (s.contains('morning'))   return Icons.wb_sunny_outlined;
//     if (s.contains('afternoon')) return Icons.wb_cloudy_outlined;
//     return Icons.restaurant_outlined;
//   }
// }

// // ─────────────────────────────────────────────────────────────────────────────
// // BREAKDOWN SHEET
// // ─────────────────────────────────────────────────────────────────────────────
// class _BreakdownSheet extends StatelessWidget {
//   final Map<String, dynamic> meal;
//   final bool isDark;
//   const _BreakdownSheet({required this.meal, required this.isDark});

//   @override
//   Widget build(BuildContext context) {
//     final mealName = meal['meal_name'] as String? ?? '';
//     final totals   = meal['totals']   as Map<String, dynamic>? ?? {};
//     final foods    = meal['foods']    as List<dynamic>? ?? [];

//     return DraggableScrollableSheet(
//       initialChildSize: 0.75, minChildSize: 0.5, maxChildSize: 0.95,
//       builder: (_, ctrl) => Container(
//         decoration: BoxDecoration(
//           color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
//           borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
//         ),
//         child: Column(children: [
//           const SizedBox(height: 12),
//           Center(child: Container(width: 38, height: 4,
//               decoration: BoxDecoration(
//                   color: isDark ? Colors.white24 : Colors.grey[300],
//                   borderRadius: BorderRadius.circular(2)))),
//           const SizedBox(height: 14),
//           Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 20),
//             child: Row(children: [
//               Container(
//                 padding: const EdgeInsets.all(8),
//                 decoration: BoxDecoration(
//                   color: Colors.blueAccent.withValues(alpha: 0.1),
//                   borderRadius: BorderRadius.circular(10),
//                 ),
//                 child: const Icon(Icons.analytics_outlined,
//                     color: Colors.blueAccent, size: 20),
//               ),
//               const SizedBox(width: 12),
//               Expanded(child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start, children: [
//                 Text('Meal Breakdown', style: TextStyle(fontSize: 17,
//                     fontWeight: FontWeight.bold,
//                     color: isDark ? Colors.white : Colors.black)),
//                 Text(mealName,
//                     style: const TextStyle(color: Colors.grey, fontSize: 12)),
//               ])),
//             ]),
//           ),
//           const SizedBox(height: 10),
//           Divider(color: isDark ? Colors.white12 : Colors.grey.shade100),
//           Expanded(child: ListView(
//             controller: ctrl,
//             padding: const EdgeInsets.symmetric(horizontal: 18),
//             children: [
//               const SizedBox(height: 8),
//               ...foods.map((f) => _foodCard(f, isDark)),
//               const SizedBox(height: 10),
//               _totalCard(totals, isDark),
//               const SizedBox(height: 24),
//             ],
//           )),
//         ]),
//       ),
//     );
//   }

//   Widget _foodCard(dynamic food, bool isDark) {
//     final name   = food['display_name'] as String? ?? '';
//     final serv   = food['serving_label'] as String?
//         ?? '${food['serving_g'] ?? ''}g';
//     final cal    = ((food['calories']        ?? 0) as num).toDouble();
//     final prot   = ((food['protein_g']       ?? 0) as num).toDouble();
//     final carb   = ((food['carbohydrates_g'] ?? 0) as num).toDouble();
//     final fat    = ((food['fats_g']          ?? 0) as num).toDouble();
//     final fiber  = ((food['fiber_g']         ?? 0) as num).toDouble();
//     final sugar  = ((food['sugars_g']        ?? 0) as num).toDouble();
//     final sodium = ((food['sodium_mg']       ?? 0) as num).toDouble();

//     return Container(
//       margin: const EdgeInsets.only(bottom: 12),
//       padding: const EdgeInsets.all(14),
//       decoration: BoxDecoration(
//         color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.grey.shade50,
//         borderRadius: BorderRadius.circular(14),
//         border: Border.all(
//             color: isDark ? Colors.white10 : Colors.grey.shade200),
//       ),
//       child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//         Row(children: [
//           const Icon(Icons.restaurant_rounded, size: 14, color: Color(0xFF90A955)),
//           const SizedBox(width: 8),
//           Expanded(child: Text(name, style: TextStyle(fontSize: 13,
//               fontWeight: FontWeight.bold,
//               color: isDark ? Colors.white : Colors.black))),
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
//             decoration: BoxDecoration(
//               color: const Color(0xFF90A955).withValues(alpha: 0.12),
//               borderRadius: BorderRadius.circular(5),
//             ),
//             child: Text(serv, style: const TextStyle(fontSize: 10,
//                 color: Color(0xFF4F772D), fontWeight: FontWeight.w600)),
//           ),
//         ]),
//         const SizedBox(height: 10),
//         Center(child: Text('${cal.toStringAsFixed(0)} kcal',
//             style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900,
//                 color: Color(0xFF4F772D)))),
//         const SizedBox(height: 10),
//         Row(children: [
//           _cell('Protein', '${prot.toStringAsFixed(1)}g',  Colors.blueAccent,   isDark),
//           const SizedBox(width: 6),
//           _cell('Carbs',   '${carb.toStringAsFixed(1)}g',  Colors.orangeAccent, isDark),
//           const SizedBox(width: 6),
//           _cell('Fat',     '${fat.toStringAsFixed(1)}g',   Colors.pinkAccent,   isDark),
//         ]),
//         const SizedBox(height: 6),
//         Row(children: [
//           _cell('Fiber',  '${fiber.toStringAsFixed(1)}g',  Colors.teal,      isDark),
//           const SizedBox(width: 6),
//           _cell('Sugar',  '${sugar.toStringAsFixed(1)}g',  Colors.redAccent, isDark),
//           const SizedBox(width: 6),
//           _cell('Sodium', '${sodium.toStringAsFixed(0)}mg', Colors.purple,   isDark),
//         ]),
//       ]),
//     );
//   }

//   Widget _cell(String l, String v, Color c, bool isDark) =>
//       Expanded(child: Container(
//         padding: const EdgeInsets.symmetric(vertical: 7),
//         decoration: BoxDecoration(
//           color: c.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(8)),
//         child: Column(children: [
//           Text(v, style: TextStyle(fontSize: 12,
//               fontWeight: FontWeight.bold, color: c)),
//           Text(l, style: const TextStyle(fontSize: 9, color: Colors.grey)),
//         ]),
//       ));

//   Widget _totalCard(Map<String, dynamic> t, bool isDark) {
//     final cal    = ((t['calories']        ?? 0) as num).toDouble();
//     final prot   = ((t['protein_g']       ?? 0) as num).toDouble();
//     final carb   = ((t['carbohydrates_g'] ?? 0) as num).toDouble();
//     final fat    = ((t['fats_g']          ?? 0) as num).toDouble();
//     final fiber  = ((t['fiber_g']         ?? 0) as num).toDouble();
//     final sugar  = ((t['sugars_g']        ?? 0) as num).toDouble();
//     final sodium = ((t['sodium_mg']       ?? 0) as num).toDouble();

//     return Container(
//       padding: const EdgeInsets.all(14),
//       decoration: BoxDecoration(
//         color: isDark ? const Color(0xFF2D3E2F) : const Color(0xFFE8F0E6),
//         borderRadius: BorderRadius.circular(14),
//         border: Border.all(color: const Color(0xFF4F772D).withValues(alpha: 0.2)),
//       ),
//       child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//         const Text('Meal Total', style: TextStyle(fontWeight: FontWeight.bold,
//             fontSize: 13, color: Color(0xFF4F772D))),
//         const SizedBox(height: 10),
//         Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
//           _ti('Calories', '${cal.toStringAsFixed(0)}',  'kcal', const Color(0xFF90A955), isDark),
//           _ti('Protein',  '${prot.toStringAsFixed(0)}', 'g',    Colors.blueAccent,        isDark),
//           _ti('Carbs',    '${carb.toStringAsFixed(0)}', 'g',    Colors.orangeAccent,       isDark),
//           _ti('Fat',      '${fat.toStringAsFixed(0)}',  'g',    Colors.pinkAccent,         isDark),
//         ]),
//         const SizedBox(height: 8),
//         Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
//           _ti('Fiber',  '${fiber.toStringAsFixed(1)}',  'g',  Colors.teal,      isDark),
//           _ti('Sugar',  '${sugar.toStringAsFixed(1)}',  'g',  Colors.redAccent, isDark),
//           _ti('Sodium', '${sodium.toStringAsFixed(0)}', 'mg', Colors.purple,    isDark),
//           const SizedBox(width: 50),
//         ]),
//       ]),
//     );
//   }

//   Widget _ti(String l, String v, String u, Color c, bool isDark) =>
//       Column(children: [
//         Text(v, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold,
//             color: isDark ? Colors.white : Colors.black)),
//         Text(u, style: TextStyle(fontSize: 9, color: c)),
//         Text(l, style: const TextStyle(fontSize: 9, color: Colors.grey)),
//       ]);
// }

// // ─────────────────────────────────────────────────────────────────────────────
// // SWAP SHEET
// // ─────────────────────────────────────────────────────────────────────────────
// class _SwapSheet extends StatefulWidget {
//   final Map<String, dynamic> food;
//   final Map<String, dynamic> meal;
//   final List<String>         diseaseIds;
//   final String               goal;
//   final String               gender;
//   final double               bodyFatPct;
//   final Map<String, double>  otherTotals;
//   final Map<String, dynamic> mealThresholds;
//   final void Function(Map<String, dynamic>) onSwapConfirmed;

//   const _SwapSheet({
//     required this.food, required this.meal,
//     required this.diseaseIds, required this.goal,
//     required this.gender, required this.bodyFatPct,
//     required this.otherTotals, required this.mealThresholds,
//     required this.onSwapConfirmed,
//   });

//   @override
//   State<_SwapSheet> createState() => _SwapSheetState();
// }

// class _SwapSheetState extends State<_SwapSheet> {
//   bool _loading = true;
//   String? _error;
//   List<dynamic> _alternatives = [];

//   @override
//   void initState() { super.initState(); _fetch(); }

//   Future<void> _fetch() async {
//     setState(() { _loading = true; _error = null; });
//     try {
//       final foods        = (widget.meal['foods'] as List<dynamic>? ?? []);
//       final mealType     = widget.meal['meal_type'] as String? ?? 'any';
//       final currentFoods = foods.map((f) =>
//           (f['name'] as String? ?? '').toLowerCase()).toList();

//       final res = await http.post(
//         Uri.parse('${AppConfig.aiBaseUrl}/meals/swap'),
//         headers: {'Content-Type': 'application/json'},
//         body: jsonEncode({
//           'meal_name':               widget.food['name'] ?? '',
//           'slot_type':               mealType,
//           'disease_ids':             widget.diseaseIds,
//           'target_calories':         widget.food['calories'] ?? 0,
//           'macro_target': {
//             'protein_g':       widget.food['protein_g']       ?? 0,
//             'carbohydrates_g': widget.food['carbohydrates_g'] ?? 0,
//             'fats_g':          widget.food['fats_g']          ?? 0,
//           },
//           'current_meal_foods':      currentFoods,
//           'current_meal_totals':     widget.otherTotals,
//           'disease_meal_thresholds': widget.mealThresholds,
//           'body_fat_pct':            widget.bodyFatPct,
//           'gender':                  widget.gender,
//           'goal':                    widget.goal,
//           'top_n':                   8,
//         }),
//       ).timeout(const Duration(seconds: 15));

//       if (!mounted) return;
//       if (res.statusCode == 200) {
//         final data = jsonDecode(res.body) as Map<String, dynamic>;
//         setState(() {
//           _alternatives = (data['alternatives'] as List<dynamic>?) ?? [];
//           _loading = false;
//         });
//       } else {
//         setState(() { _loading = false; _error = 'Could not load alternatives.'; });
//       }
//     } catch (e) {
//       setState(() { _loading = false; _error = 'Connection failed: $e'; });
//     }
//   }

//   void _confirm(Map<String, dynamic> alt) {
//     Navigator.pop(context);
//     widget.onSwapConfirmed(alt);
//     ScaffoldMessenger.of(context).showSnackBar(SnackBar(
//       content: Text('Swapped to ${alt['display_name'] ?? alt['name'] ?? 'new item'}'),
//       backgroundColor: const Color(0xFF4F772D),
//       behavior: SnackBarBehavior.floating,
//     ));
//   }

//   @override
//   Widget build(BuildContext context) {
//     final isDark   = Theme.of(context).brightness == Brightness.dark;
//     final origName = widget.food['display_name'] as String?
//         ?? widget.food['name'] as String? ?? '';
//     final origCal  = ((widget.food['calories'] ?? 0) as num).toDouble();
//     final origServ = widget.food['serving_label'] as String?
//         ?? '${widget.food['serving_g'] ?? ''}g';

//     return DraggableScrollableSheet(
//       initialChildSize: 0.75, minChildSize: 0.5, maxChildSize: 0.95,
//       builder: (_, ctrl) => Container(
//         decoration: BoxDecoration(
//           color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
//           borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
//         ),
//         child: Column(children: [
//           const SizedBox(height: 12),
//           Center(child: Container(width: 38, height: 4,
//               decoration: BoxDecoration(
//                   color: isDark ? Colors.white24 : Colors.grey[300],
//                   borderRadius: BorderRadius.circular(2)))),
//           const SizedBox(height: 14),
//           Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 20),
//             child: Row(children: [
//               Container(
//                 padding: const EdgeInsets.all(8),
//                 decoration: BoxDecoration(
//                   color: const Color(0xFF4F772D).withValues(alpha: 0.1),
//                   borderRadius: BorderRadius.circular(10),
//                 ),
//                 child: const Icon(Icons.swap_horiz_rounded,
//                     color: Color(0xFF4F772D), size: 20),
//               ),
//               const SizedBox(width: 12),
//               Expanded(child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start, children: [
//                 Text('Swap Food', style: TextStyle(fontSize: 17,
//                     fontWeight: FontWeight.bold,
//                     color: isDark ? Colors.white : Colors.black)),
//                 Text('Replacing: $origName',
//                     style: const TextStyle(color: Colors.grey, fontSize: 11),
//                     maxLines: 1, overflow: TextOverflow.ellipsis),
//               ])),
//             ]),
//           ),
//           const SizedBox(height: 10),
//           Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 20),
//             child: Container(
//               width: double.infinity,
//               padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
//               decoration: BoxDecoration(
//                 color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.grey.shade50,
//                 borderRadius: BorderRadius.circular(10),
//                 border: Border.all(
//                     color: isDark ? Colors.white10 : Colors.grey.shade200),
//               ),
//               child: Row(children: [
//                 const Icon(Icons.restaurant_rounded, size: 13, color: Colors.grey),
//                 const SizedBox(width: 7),
//                 Expanded(child: Text('$origName  ·  $origServ',
//                     style: TextStyle(fontSize: 12,
//                         color: isDark ? Colors.white54 : Colors.grey))),
//                 Text('${origCal.toStringAsFixed(0)} kcal',
//                     style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold,
//                         color: isDark ? Colors.white54 : Colors.grey)),
//               ]),
//             ),
//           ),
//           const SizedBox(height: 6),
//           const Padding(
//             padding: EdgeInsets.symmetric(horizontal: 20),
//             child: Row(children: [
//               Icon(Icons.arrow_downward_rounded,
//                   size: 13, color: Color(0xFF90A955)),
//               SizedBox(width: 5),
//               Text('Choose a replacement',
//                   style: TextStyle(fontSize: 11, color: Color(0xFF4F772D),
//                       fontWeight: FontWeight.w600)),
//             ]),
//           ),
//           const SizedBox(height: 6),
//           Divider(color: isDark ? Colors.white12 : Colors.grey.shade100),
//           Expanded(
//             child: _loading
//                 ? const Center(child: Column(
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     children: [
//                       CircularProgressIndicator(
//                           color: Color(0xFF90A955), strokeWidth: 2),
//                       SizedBox(height: 14),
//                       Text('Finding best alternatives…',
//                           style: TextStyle(color: Colors.grey, fontSize: 13)),
//                     ]))
//                 : _error != null
//                     ? Center(child: Padding(
//                         padding: const EdgeInsets.all(30),
//                         child: Column(
//                             mainAxisAlignment: MainAxisAlignment.center,
//                             children: [
//                           const Icon(Icons.error_outline,
//                               color: Colors.grey, size: 44),
//                           const SizedBox(height: 14),
//                           Text(_error!, textAlign: TextAlign.center,
//                               style: const TextStyle(
//                                   color: Colors.grey, fontSize: 13)),
//                           const SizedBox(height: 18),
//                           ElevatedButton(
//                             onPressed: _fetch,
//                             style: ElevatedButton.styleFrom(
//                                 backgroundColor: const Color(0xFF4F772D)),
//                             child: const Text('Retry',
//                                 style: TextStyle(color: Colors.white))),
//                         ])))
//                     : _alternatives.isEmpty
//                         ? const Center(child: Text(
//                             'No alternatives found for this food.',
//                             style: TextStyle(color: Colors.grey)))
//                         : ListView.builder(
//                             controller: ctrl,
//                             padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
//                             itemCount: _alternatives.length,
//                             itemBuilder: (_, i) =>
//                                 _altCard(_alternatives[i], isDark),
//                           ),
//           ),
//         ]),
//       ),
//     );
//   }

//   Widget _altCard(dynamic alt, bool isDark) {
//     final name     = alt['display_name'] as String?
//         ?? (alt['name'] as String? ?? '').replaceAll('_', ' ')
//             .split(' ').map((w) => w.isEmpty ? '' :
//                 '${w[0].toUpperCase()}${w.substring(1)}').join(' ');
//     final serving  = alt['serving_label'] as String?
//         ?? '${alt['serving_g'] ?? ''}g';
//     final cal      = ((alt['calories']          ?? 0) as num).toDouble();
//     final prot     = ((alt['protein_g']         ?? 0) as num).toDouble();
//     final carb     = ((alt['carbohydrates_g']   ?? 0) as num).toDouble();
//     final fat      = ((alt['fats_g']            ?? 0) as num).toDouble();
//     final score    = ((alt['health_score']      ?? 0) as num).toDouble();
//     final matchPct = ((alt['calorie_match_pct'] ?? 0) as num).toDouble();
//     final isSafe   = alt['swap_safe'] != false;
//     final diff     = alt['macro_diff'] as Map<String, dynamic>? ?? {};
//     final calDiff  = ((diff['calories'] ?? 0) as num).toDouble();
//     final mc = matchPct >= 95 ? const Color(0xFF4F772D)
//         : matchPct >= 80 ? Colors.orange : Colors.red;

//     return Opacity(
//       opacity: isSafe ? 1.0 : 0.45,
//       child: GestureDetector(
//         onTap: isSafe ? () => _confirm(alt as Map<String, dynamic>) : null,
//         child: Container(
//           margin: const EdgeInsets.only(bottom: 10),
//           padding: const EdgeInsets.all(13),
//           decoration: BoxDecoration(
//             color: isDark ? const Color(0xFF252525) : Colors.white,
//             borderRadius: BorderRadius.circular(14),
//             border: Border.all(color: isSafe
//                 ? (isDark ? Colors.white12 : Colors.grey.shade200)
//                 : Colors.red.withValues(alpha: 0.3)),
//             boxShadow: isDark ? [] : [BoxShadow(
//                 color: Colors.black.withValues(alpha: 0.03),
//                 blurRadius: 5, offset: const Offset(0, 2))],
//           ),
//           child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//             Row(children: [
//               Expanded(child: Text(name, style: TextStyle(fontSize: 13,
//                   fontWeight: FontWeight.bold,
//                   color: isDark ? Colors.white : Colors.black))),
//               Container(
//                 padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
//                 decoration: BoxDecoration(
//                     color: mc.withValues(alpha: 0.12),
//                     borderRadius: BorderRadius.circular(5)),
//                 child: Text('${matchPct.toStringAsFixed(0)}%',
//                     style: TextStyle(fontSize: 10, color: mc,
//                         fontWeight: FontWeight.bold)),
//               ),
//               const SizedBox(width: 6),
//               Text('★${score.toStringAsFixed(1)}',
//                   style: const TextStyle(fontSize: 10,
//                       color: Color(0xFF90A955), fontWeight: FontWeight.w600)),
//             ]),
//             const SizedBox(height: 5),
//             Row(children: [
//               Text(serving, style: const TextStyle(fontSize: 11, color: Colors.grey)),
//               const SizedBox(width: 10),
//               Text('${cal.toStringAsFixed(0)} kcal',
//                   style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
//                       color: isDark ? Colors.white70 : Colors.black87)),
//               if (calDiff != 0) ...[
//                 const SizedBox(width: 5),
//                 Text(
//                   calDiff > 0 ? '+${calDiff.toStringAsFixed(0)}' : calDiff.toStringAsFixed(0),
//                   style: TextStyle(fontSize: 10,
//                       color: calDiff > 0 ? Colors.red : const Color(0xFF4F772D))),
//               ],
//             ]),
//             const SizedBox(height: 6),
//             Row(children: [
//               _mm('P', '${prot.toStringAsFixed(0)}g', Colors.blueAccent),
//               const SizedBox(width: 6),
//               _mm('C', '${carb.toStringAsFixed(0)}g', Colors.orangeAccent),
//               const SizedBox(width: 6),
//               _mm('F', '${fat.toStringAsFixed(0)}g',  Colors.pinkAccent),
//               const Spacer(),
//               if (!isSafe)
//                 Container(
//                   padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
//                   decoration: BoxDecoration(
//                     color: Colors.red.withValues(alpha: 0.1),
//                     borderRadius: BorderRadius.circular(5)),
//                   child: const Text('⚠ Limit exceeded',
//                       style: TextStyle(fontSize: 9, color: Colors.red)))
//               else
//                 Container(
//                   padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
//                   decoration: BoxDecoration(
//                     color: const Color(0xFF4F772D).withValues(alpha: 0.1),
//                     borderRadius: BorderRadius.circular(5)),
//                   child: const Row(mainAxisSize: MainAxisSize.min, children: [
//                     Icon(Icons.swap_horiz_rounded, size: 11,
//                         color: Color(0xFF4F772D)),
//                     SizedBox(width: 3),
//                     Text('Tap to swap', style: TextStyle(fontSize: 9,
//                         color: Color(0xFF4F772D),
//                         fontWeight: FontWeight.w600)),
//                   ])),
//             ]),
//             if (alt['new_meal_totals'] != null) ...[
//               const SizedBox(height: 6),
//               Container(
//                 padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
//                 decoration: BoxDecoration(
//                   color: isDark
//                       ? Colors.white.withValues(alpha: 0.03)
//                       : Colors.grey.shade50,
//                   borderRadius: BorderRadius.circular(7),
//                 ),
//                 child: Text(
//                   'New meal: ${((alt["new_meal_totals"]["calories"] ?? 0) as num).toStringAsFixed(0)} kcal'
//                   ' · P${((alt["new_meal_totals"]["protein_g"] ?? 0) as num).toStringAsFixed(0)}g'
//                   ' · C${((alt["new_meal_totals"]["carbohydrates_g"] ?? 0) as num).toStringAsFixed(0)}g'
//                   ' · F${((alt["new_meal_totals"]["fats_g"] ?? 0) as num).toStringAsFixed(0)}g',
//                   style: const TextStyle(fontSize: 10,
//                       fontWeight: FontWeight.w500, color: Colors.grey),
//                   overflow: TextOverflow.ellipsis,
//                 ),
//               ),
//             ],
//           ]),
//         ),
//       ),
//     );
//   }

//   Widget _mm(String l, String v, Color c) => Container(
//         padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
//         decoration: BoxDecoration(
//           color: c.withValues(alpha: 0.09),
//           borderRadius: BorderRadius.circular(5),
//         ),
//         child: Text('$l $v',
//             style: TextStyle(fontSize: 10, color: c,
//                 fontWeight: FontWeight.w600)),
//       );
// }













// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:http/http.dart' as http;
// import 'package:provider/provider.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import 'dart:convert';
// import '../config.dart';
// import 'app_state.dart';

// class MealsTab extends StatefulWidget {
//   final VoidCallback onBackToHome;
//   const MealsTab({super.key, required this.onBackToHome});

//   @override
//   State<MealsTab> createState() => _MealsTabState();
// }

// class _MealsTabState extends State<MealsTab> {
//   bool   _isLoading = false;
//   bool   _hasError  = false;
//   String _errorMsg  = '';

//   Map<String, dynamic> _plan       = {};
//   final Set<String>    _checkedKeys = {};

//   // Local intake mirrors — synced from server and pushed to AppState
//   double _caloriesEaten = 0;
//   double _proteinEaten  = 0;
//   double _carbsEaten    = 0;
//   double _fatEaten      = 0;

//   // ── Date helper ────────────────────────────────────────────────────────────
//   String _todayStr() {
//     final n = DateTime.now();
//     return '${n.year}-${n.month.toString().padLeft(2, "0")}-${n.day.toString().padLeft(2, "0")}';
//   }

//   int _lastPlanVersion = 0;

//   @override
//   void initState() {
//     super.initState();
//     _init();
//   }

//   @override
//   void didChangeDependencies() {
//     super.didChangeDependencies();
//     final appState = context.read<AppState>();
//     // Reload if plan was changed externally (e.g. profile edit reset it)
//     if (appState.planVersion != _lastPlanVersion) {
//       _lastPlanVersion = appState.planVersion;
//       if (!_isLoading) _init();
//     }
//   }

//   // ── INIT: load cached plan for today, restore today's checks ──────────────
//   Future<void> _init() async {
//     setState(() { _isLoading = true; _hasError = false; });

//     final prefs  = await SharedPreferences.getInstance();
//     final userId = prefs.getString('userId') ?? '';

//     if (userId.isEmpty) {
//       setState(() {
//         _isLoading = false; _hasError = true;
//         _errorMsg  = 'User session not found. Please log in again.';
//       });
//       return;
//     }

//     final cached   = prefs.getString('cachedMealPlan')     ?? '';
//     final planDate = prefs.getString('cachedMealPlanDate') ?? '';
//     final today    = _todayStr();

//     if (cached.isEmpty || planDate != today) {
//       // No plan for today — clear stale cache and show empty view
//       await prefs.remove('cachedMealPlan');
//       await prefs.remove('cachedMealPlanDate');
//       if (mounted) setState(() => _isLoading = false);
//       return;
//     }

//     // Plan is for today — load it
//     final plan = jsonDecode(cached) as Map<String, dynamic>;

//     // Restore today's checked state from server (BEFORE setting state)
//     await _fetchAndRestoreIntake(userId);

//     if (mounted) setState(() { _plan = plan; _isLoading = false; });
//   }

//   // ── Fetch today's intake from server and restore checks ───────────────────
//   Future<void> _fetchAndRestoreIntake(String userId) async {
//     try {
//       final res = await http.get(
//         Uri.parse('${AppConfig.baseUrl}/daily/today/$userId'),
//       ).timeout(const Duration(seconds: 8));

//       if (!mounted || res.statusCode != 200) return;
//       final data    = jsonDecode(res.body) as Map<String, dynamic>;
//       final checked = (data['checkedFoods'] as List<dynamic>?) ?? [];

//       final keys = checked
//           .map((f) => f['name'] as String? ?? '')
//           .where((k) => k.contains('_'))
//           .toSet();

//       final cal  = (data['caloriesEaten'] ?? 0).toDouble();
//       final prot = (data['proteinEaten']  ?? 0).toDouble();
//       final carb = (data['carbsEaten']    ?? 0).toDouble();
//       final fat  = (data['fatEaten']      ?? 0).toDouble();

//       // Update local state
//       _checkedKeys
//         ..clear()
//         ..addAll(keys);
//       _caloriesEaten = cal;
//       _proteinEaten  = prot;
//       _carbsEaten    = carb;
//       _fatEaten      = fat;

//       // Push to AppState so home/progress tabs update immediately
//       if (mounted) {
//         context.read<AppState>().updateIntake(
//           calories: cal, protein: prot, carbs: carb, fat: fat,
//         );
//       }
//     } catch (_) {}
//   }

//   // ── PULL TO REFRESH on plan view: reload state, do NOT regenerate plan ─────
//   Future<void> _onRefresh() async {
//     final prefs  = await SharedPreferences.getInstance();
//     final userId = prefs.getString('userId') ?? '';
//     if (userId.isEmpty) return;
//     await _fetchAndRestoreIntake(userId);
//     if (mounted) setState(() {}); // redraw with updated checks
//   }

//   // ── GENERATE PLAN: calls AI, saves to server + prefs ─────────────────────
//   Future<void> _generatePlan() async {
//     setState(() { _isLoading = true; _hasError = false; });

//     // Clear everything
//     _plan         = {};
//     _checkedKeys.clear();
//     _caloriesEaten = 0;
//     _proteinEaten  = 0;
//     _carbsEaten    = 0;
//     _fatEaten      = 0;
//     if (mounted) context.read<AppState>().resetIntake();

//     final prefs  = await SharedPreferences.getInstance();
//     final userId = prefs.getString('userId') ?? '';

//     if (userId.isEmpty) {
//       setState(() {
//         _isLoading = false; _hasError = true;
//         _errorMsg  = 'User session not found. Please log in again.';
//       });
//       return;
//     }

//     try {
//       final goal       = prefs.getString('fitnessGoal')   ?? 'maintain_weight';
//       final dailyCal   = prefs.getDouble('dailyCalories') ?? 2000.0;
//       final bmr        = prefs.getDouble('bmr')           ?? 1500.0;
//       final leanMass   = prefs.getDouble('leanMassKg')    ?? 0.0;
//       final bodyFat    = prefs.getDouble('bodyFatPct')    ?? 0.0;
//       final gender     = prefs.getString('gender')        ?? 'male';
//       final diseaseIds = prefs.getStringList('diseaseIds') ?? [];

//       final now       = DateTime.now();
//       final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays;
//       final userHash  = userId.codeUnits.fold(0, (a, b) => a + b) % 1000;
//       final seed      = (dayOfYear * 31 + userHash) % 100000;

//       final aiRes = await http.post(
//         Uri.parse('${AppConfig.aiBaseUrl}/meal-plan/generate'),
//         headers: {'Content-Type': 'application/json'},
//         body: jsonEncode({
//           'daily_calories': dailyCal, 'bmr': bmr,
//           'lean_mass_kg': leanMass, 'body_fat_pct': bodyFat,
//           'gender': gender, 'goal': goal,
//           'disease_ids': diseaseIds, 'seed': seed,
//         }),
//       ).timeout(const Duration(seconds: 25));

//       if (!mounted) return;

//       if (aiRes.statusCode != 200) {
//         setState(() {
//           _isLoading = false; _hasError = true;
//           _errorMsg  = 'AI server error. Make sure the Python server is running.';
//         });
//         return;
//       }

//       final plan    = jsonDecode(aiRes.body) as Map<String, dynamic>;
//       final today   = _todayStr();

//       await prefs.setString('cachedMealPlan',     aiRes.body);
//       await prefs.setString('cachedMealPlanDate', today);

//       // Save to MongoDB (fire and forget)
//       http.post(
//         Uri.parse('${AppConfig.baseUrl}/meal-plan/$userId'),
//         headers: {'Content-Type': 'application/json'},
//         body: jsonEncode({'plan': plan, 'seed': seed, 'forceNew': false}),
//       ).timeout(const Duration(seconds: 10))
//           .catchError((e) => http.Response('', 500));

//       if (!mounted) return;
//       setState(() { _plan = plan; _isLoading = false; });

//       // Notify home and progress tabs that the plan changed
//       if (mounted) context.read<AppState>().triggerPlanChange();

//     } catch (e) {
//       if (!mounted) return;
//       setState(() {
//         _isLoading = false; _hasError = true;
//         _errorMsg  = 'Connection failed. Check that both servers are running.';
//       });
//     }
//   }

//   // ── Toggle food checked/unchecked ─────────────────────────────────────────
//   Future<void> _toggleFood(String key, Map<String, dynamic> food,
//       String mealName) async {
//     HapticFeedback.lightImpact();

//     final nowChecked = !_checkedKeys.contains(key);
//     setState(() {
//       if (nowChecked) { _checkedKeys.add(key); }
//       else            { _checkedKeys.remove(key); }
//     });

//     final prefs  = await SharedPreferences.getInstance();
//     final userId = prefs.getString('userId') ?? '';
//     if (userId.isEmpty) return;

//     // Build full checked list
//     final checkedFoods = <Map<String, dynamic>>[];
//     final meals = (_plan['meals'] as List<dynamic>?) ?? [];
//     for (int mi = 0; mi < meals.length; mi++) {
//       final mealFoods = (meals[mi]['foods'] as List<dynamic>?) ?? [];
//       final mName     = meals[mi]['meal_name'] as String? ?? '';
//       for (int fi = 0; fi < mealFoods.length; fi++) {
//         if (_checkedKeys.contains('${mi}_$fi')) {
//           final f = mealFoods[fi] as Map<String, dynamic>;
//           checkedFoods.add({
//             'name':            '${mi}_$fi',
//             'display_name':    f['display_name']    ?? '',
//             'meal_name':       mName,
//             'calories':        f['calories']        ?? 0,
//             'protein_g':       f['protein_g']       ?? 0,
//             'carbohydrates_g': f['carbohydrates_g'] ?? 0,
//             'fats_g':          f['fats_g']          ?? 0,
//           });
//         }
//       }
//     }

//     // Plan targets for commitment score
//     final dt = (_plan['daily_totals'] as Map<String, dynamic>?) ?? {};
//     final planTargets = {
//       'calories':  ((dt['calories']        ?? 0) as num).toDouble(),
//       'protein_g': ((dt['protein_g']       ?? 0) as num).toDouble(),
//       'carbs_g':   ((dt['carbohydrates_g'] ?? 0) as num).toDouble(),
//       'fat_g':     ((dt['fats_g']          ?? 0) as num).toDouble(),
//     };

//     try {
//       final res = await http.patch(
//         Uri.parse('${AppConfig.baseUrl}/daily/intake/$userId'),
//         headers: {'Content-Type': 'application/json'},
//         body: jsonEncode({
//           'checkedFoods': checkedFoods,
//           'planTargets':  planTargets,
//         }),
//       ).timeout(const Duration(seconds: 8));

//       if (!mounted) return;
//       if (res.statusCode == 200) {
//         final data = jsonDecode(res.body) as Map<String, dynamic>;
//         final cal  = (data['caloriesEaten'] ?? 0).toDouble();
//         final prot = (data['proteinEaten']  ?? 0).toDouble();
//         final carb = (data['carbsEaten']    ?? 0).toDouble();
//         final fat  = (data['fatEaten']      ?? 0).toDouble();

//         setState(() {
//           _caloriesEaten = cal;
//           _proteinEaten  = prot;
//           _carbsEaten    = carb;
//           _fatEaten      = fat;
//         });

//         // Push to AppState → home/progress tabs update immediately
//         if (mounted) {
//           context.read<AppState>().updateIntake(
//             calories: cal, protein: prot, carbs: carb, fat: fat,
//           );
//         }
//       }
//     } catch (_) {}
//   }

//   // ── Swap ──────────────────────────────────────────────────────────────────
//   Future<void> _openSwap({
//     required Map<String, dynamic> food,
//     required Map<String, dynamic> meal,
//     required int mealIndex,
//     required int foodIndex,
//   }) async {
//     final prefs          = await SharedPreferences.getInstance();
//     final diseaseIds     = prefs.getStringList('diseaseIds') ?? [];
//     final goal           = prefs.getString('fitnessGoal')   ?? 'maintain_weight';
//     final gender         = prefs.getString('gender')        ?? 'male';
//     final bodyFat        = prefs.getDouble('bodyFatPct')    ?? 0.0;
//     final mealThresholds = (_plan['meta']?['meal_thresholds']
//         as Map<String, dynamic>?) ?? {};

//     final foods       = (meal['foods'] as List<dynamic>? ?? []);
//     final otherTotals = <String, double>{
//       'carbohydrates_g': 0, 'sugars_g': 0,
//       'sodium_mg': 0, 'fats_g': 0, 'calories': 0, 'protein_g': 0,
//     };
//     for (int i = 0; i < foods.length; i++) {
//       if (i == foodIndex) continue;
//       final f = foods[i] as Map<String, dynamic>;
//       otherTotals['carbohydrates_g'] = otherTotals['carbohydrates_g']! + ((f['carbohydrates_g'] ?? 0) as num).toDouble();
//       otherTotals['sugars_g']        = otherTotals['sugars_g']!        + ((f['sugars_g']        ?? 0) as num).toDouble();
//       otherTotals['sodium_mg']       = otherTotals['sodium_mg']!       + ((f['sodium_mg']       ?? 0) as num).toDouble();
//       otherTotals['fats_g']          = otherTotals['fats_g']!          + ((f['fats_g']          ?? 0) as num).toDouble();
//       otherTotals['calories']        = otherTotals['calories']!        + ((f['calories']        ?? 0) as num).toDouble();
//       otherTotals['protein_g']       = otherTotals['protein_g']!       + ((f['protein_g']       ?? 0) as num).toDouble();
//     }

//     if (!mounted) return;
//     showModalBottomSheet(
//       context: context,
//       isScrollControlled: true,
//       backgroundColor: Colors.transparent,
//       builder: (_) => _SwapSheet(
//         food: food, meal: meal,
//         diseaseIds: diseaseIds, goal: goal,
//         gender: gender, bodyFatPct: bodyFat,
//         otherTotals: otherTotals, mealThresholds: mealThresholds,
//         onSwapConfirmed: (alt) => _applySwap(
//           mealIndex: mealIndex, foodIndex: foodIndex, newFood: alt,
//         ),
//       ),
//     );
//   }

//   Future<void> _applySwap({
//     required int mealIndex,
//     required int foodIndex,
//     required Map<String, dynamic> newFood,
//   }) async {
//     final key = '${mealIndex}_$foodIndex';
//     if (_checkedKeys.contains(key)) _checkedKeys.remove(key);

//     setState(() {
//       final meals = (_plan['meals'] as List<dynamic>);
//       final foods = (meals[mealIndex]['foods'] as List<dynamic>);
//       foods[foodIndex] = {
//         'name':            newFood['name']            ?? '',
//         'display_name':    newFood['display_name']    ?? '',
//         'serving_g':       newFood['serving_g']       ?? 0,
//         'serving_label':   newFood['serving_label']   ?? '',
//         'calories':        newFood['calories']        ?? 0,
//         'protein_g':       newFood['protein_g']       ?? 0,
//         'carbohydrates_g': newFood['carbohydrates_g'] ?? 0,
//         'fats_g':          newFood['fats_g']          ?? 0,
//         'fiber_g':         newFood['fiber_g']         ?? 0,
//         'sugars_g':        newFood['sugars_g']        ?? 0,
//         'sodium_mg':       newFood['sodium_mg']       ?? 0,
//       };
//       double cal=0, prot=0, carb=0, fat=0, fiber=0, sugar=0, sodium=0;
//       for (final f in foods) {
//         cal    += ((f['calories']        ?? 0) as num).toDouble();
//         prot   += ((f['protein_g']       ?? 0) as num).toDouble();
//         carb   += ((f['carbohydrates_g'] ?? 0) as num).toDouble();
//         fat    += ((f['fats_g']          ?? 0) as num).toDouble();
//         fiber  += ((f['fiber_g']         ?? 0) as num).toDouble();
//         sugar  += ((f['sugars_g']        ?? 0) as num).toDouble();
//         sodium += ((f['sodium_mg']       ?? 0) as num).toDouble();
//       }
//       meals[mealIndex]['totals'] = {
//         'calories':        double.parse(cal.toStringAsFixed(1)),
//         'protein_g':       double.parse(prot.toStringAsFixed(1)),
//         'carbohydrates_g': double.parse(carb.toStringAsFixed(1)),
//         'fats_g':          double.parse(fat.toStringAsFixed(1)),
//         'fiber_g':         double.parse(fiber.toStringAsFixed(1)),
//         'sugars_g':        double.parse(sugar.toStringAsFixed(1)),
//         'sodium_mg':       double.parse(sodium.toStringAsFixed(1)),
//       };
//       double dcal=0, dprot=0, dcarb=0, dfat=0;
//       for (final m in meals) {
//         dcal  += ((m['totals']?['calories']        ?? 0) as num).toDouble();
//         dprot += ((m['totals']?['protein_g']       ?? 0) as num).toDouble();
//         dcarb += ((m['totals']?['carbohydrates_g'] ?? 0) as num).toDouble();
//         dfat  += ((m['totals']?['fats_g']          ?? 0) as num).toDouble();
//       }
//       _plan['daily_totals'] = {
//         'calories':        double.parse(dcal.toStringAsFixed(1)),
//         'protein_g':       double.parse(dprot.toStringAsFixed(1)),
//         'carbohydrates_g': double.parse(dcarb.toStringAsFixed(1)),
//         'fats_g':          double.parse(dfat.toStringAsFixed(1)),
//       };
//     });

//     final prefs  = await SharedPreferences.getInstance();
//     final userId = prefs.getString('userId') ?? '';
//     await prefs.setString('cachedMealPlan', jsonEncode(_plan));
//     if (userId.isNotEmpty) {
//       http.post(
//         Uri.parse('${AppConfig.baseUrl}/meal-plan/$userId'),
//         headers: {'Content-Type': 'application/json'},
//         body: jsonEncode({'plan': _plan, 'seed': 0, 'forceNew': false}),
//       ).timeout(const Duration(seconds: 8))
//           .catchError((e) => http.Response('', 500));
//     }
//     // Notify home tab that plan totals changed
//     if (mounted) context.read<AppState>().triggerPlanChange();
//   }

//   void _showBreakdown(Map<String, dynamic> meal, bool isDark) {
//     showModalBottomSheet(
//       context: context,
//       isScrollControlled: true,
//       backgroundColor: Colors.transparent,
//       builder: (_) => _BreakdownSheet(meal: meal, isDark: isDark),
//     );
//   }

//   List<dynamic> get _meals  => (_plan['meals']        as List<dynamic>?)         ?? [];
//   Map<String, dynamic> get _daily => (_plan['daily_totals'] as Map<String, dynamic>?) ?? {};
//   double get _dailyTarget   => (_daily['calories']    ?? 0).toDouble();

//   // ── Build ──────────────────────────────────────────────────────────────────
//   @override
//   Widget build(BuildContext context) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;

//     return Scaffold(
//       backgroundColor: Theme.of(context).scaffoldBackgroundColor,
//       appBar: AppBar(
//         backgroundColor: Theme.of(context).scaffoldBackgroundColor,
//         elevation: 0, centerTitle: true,
//         leading: IconButton(
//           icon: Icon(Icons.arrow_back_ios_new,
//               color: isDark ? Colors.white : Colors.black, size: 20),
//           onPressed: widget.onBackToHome,
//         ),
//         title: Text('Nutrigen Meals',
//             style: TextStyle(
//                 color: isDark ? Colors.white : Colors.black,
//                 fontWeight: FontWeight.bold)),
//       ),
//       body: _isLoading
//           ? _loadingView(isDark)
//           : _hasError
//               ? _errorView(isDark)
//               : _meals.isEmpty
//                   ? RefreshIndicator(
//                       onRefresh: _generatePlan, // empty view: pull = generate
//                       color: const Color(0xFF52B788),
//                       child: _emptyView(isDark),
//                     )
//                   : RefreshIndicator(
//                       onRefresh: _onRefresh,    // plan view: pull = reload state only
//                       color: const Color(0xFF52B788),
//                       child: _planView(isDark),
//                     ),
//     );
//   }

//   Widget _loadingView(bool isDark) => Center(
//         child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
//           CircularProgressIndicator(
//               color: isDark ? Colors.white : Colors.black, strokeWidth: 3),
//           const SizedBox(height: 24),
//           Text('Generating your personalised plan…',
//               style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold,
//                   color: isDark ? Colors.white : Colors.black)),
//           const SizedBox(height: 6),
//           const Text('Analysing your goals and health conditions',
//               style: TextStyle(color: Colors.grey, fontSize: 13)),
//         ]),
//       );

//   Widget _errorView(bool isDark) => Center(
//         child: Padding(
//           padding: const EdgeInsets.symmetric(horizontal: 30),
//           child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
//             const Icon(Icons.cloud_off_rounded, size: 64, color: Colors.grey),
//             const SizedBox(height: 20),
//             Text(_errorMsg, textAlign: TextAlign.center,
//                 style: const TextStyle(color: Colors.grey, fontSize: 14)),
//             const SizedBox(height: 30),
//             SizedBox(
//               width: double.infinity, height: 52,
//               child: ElevatedButton(
//                 onPressed: _generatePlan,
//                 style: ElevatedButton.styleFrom(
//                     backgroundColor: isDark ? Colors.white : Colors.black,
//                     shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(14))),
//                 child: Text('Try Again',
//                     style: TextStyle(color: isDark ? Colors.black : Colors.white,
//                         fontWeight: FontWeight.bold)),
//               ),
//             ),
//           ]),
//         ),
//       );

//   Widget _emptyView(bool isDark) => SingleChildScrollView(
//         physics: const AlwaysScrollableScrollPhysics(),
//         child: SizedBox(
//           height: 650,
//           child: Center(child: Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 30),
//             child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
//               Container(
//                 padding: const EdgeInsets.all(28),
//                 decoration: BoxDecoration(
//                   color: isDark
//                       ? Colors.white.withValues(alpha: 0.05)
//                       : const Color(0xFFF0FFF4),
//                   shape: BoxShape.circle,
//                 ),
//                 child: Icon(Icons.restaurant_menu_rounded,
//                     size: 80, color: isDark ? Colors.white : Colors.black),
//               ),
//               const SizedBox(height: 28),
//               Text('No active diet plan',
//                   style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold,
//                       color: isDark ? Colors.white : Colors.black)),
//               const SizedBox(height: 10),
//               const Text(
//                 'Your plan was cleared after updating your profile.\n'
//                 'Generate a new one based on your updated goals.',
//                 textAlign: TextAlign.center,
//                 style: TextStyle(color: Colors.grey, fontSize: 14, height: 1.5),
//               ),
//               const SizedBox(height: 12),
//               const Text(
//                 'Pull down to refresh or tap the button below.',
//                 textAlign: TextAlign.center,
//                 style: TextStyle(color: Color(0xFF52B788), fontSize: 13,
//                     fontWeight: FontWeight.w500),
//               ),
//               const SizedBox(height: 36),
//               SizedBox(
//                 width: double.infinity, height: 56,
//                 child: ElevatedButton(
//                   onPressed: _generatePlan,
//                   style: ElevatedButton.styleFrom(
//                       backgroundColor: isDark ? Colors.white : Colors.black,
//                       elevation: 0,
//                       shape: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(14))),
//                   child: Text('Generate My Diet Plan',
//                       style: TextStyle(
//                           color: isDark ? Colors.black : Colors.white,
//                           fontSize: 16, fontWeight: FontWeight.bold)),
//                 ),
//               ),
//             ]),
//           )),
//         ),
//       );

//   Widget _planView(bool isDark) => SingleChildScrollView(
//         physics: const AlwaysScrollableScrollPhysics(),
//         padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
//         child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//           _intakeCard(isDark),
//           const SizedBox(height: 12),
//           _plannedCard(isDark),
//           const SizedBox(height: 16),
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
//             decoration: BoxDecoration(
//               color: const Color(0xFF52B788).withValues(alpha: 0.08),
//               borderRadius: BorderRadius.circular(12),
//               border: Border.all(
//                   color: const Color(0xFF52B788).withValues(alpha: 0.2)),
//             ),
//             child: const Row(children: [
//               Icon(Icons.touch_app_outlined, color: Color(0xFF2D6A4F), size: 16),
//               SizedBox(width: 8),
//               Expanded(child: Text(
//                 'Tap a food row to mark it as eaten · Pull down to sync',
//                 style: TextStyle(fontSize: 12, color: Color(0xFF2D6A4F),
//                     fontWeight: FontWeight.w500),
//               )),
//             ]),
//           ),
//           const SizedBox(height: 20),
//           Text('Your Meals Today',
//               style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold,
//                   color: isDark ? Colors.white : const Color(0xFF2D6A4F))),
//           const SizedBox(height: 14),
//           ...List.generate(_meals.length, (i) => _mealCard(_meals[i], i, isDark)),
//           if ((_plan['disease_info']?['warnings'] as List?)?.isNotEmpty ?? false)
//             _warningsCard(isDark),
//           const SizedBox(height: 30),
//         ]),
//       );

//   // ── Intake card ────────────────────────────────────────────────────────────
//   Widget _intakeCard(bool isDark) {
//     final target    = _dailyTarget > 0 ? _dailyTarget : 2000.0;
//     final pct       = (_caloriesEaten / target).clamp(0.0, 1.0);
//     final over      = _caloriesEaten > target;
//     final barColor  = over ? Colors.red : const Color(0xFF52B788);
//     final remaining = (target - _caloriesEaten).clamp(0.0, double.infinity);

//     return Container(
//       padding: const EdgeInsets.all(18),
//       decoration: BoxDecoration(
//         color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
//         borderRadius: BorderRadius.circular(20),
//         boxShadow: isDark ? [] : [BoxShadow(
//             color: Colors.black.withValues(alpha: 0.04),
//             blurRadius: 10, offset: const Offset(0, 4))],
//       ),
//       child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//         Row(children: [
//           const Icon(Icons.check_circle_outline,
//               color: Color(0xFF52B788), size: 18),
//           const SizedBox(width: 8),
//           Text("Today's Eaten",
//               style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14,
//                   color: isDark ? Colors.white : Colors.black)),
//           const Spacer(),
//           Text(
//             over
//                 ? 'Over by ${(_caloriesEaten - target).toStringAsFixed(0)} kcal'
//                 : '${remaining.toStringAsFixed(0)} kcal remaining',
//             style: TextStyle(fontSize: 11, color: barColor,
//                 fontWeight: FontWeight.w600),
//           ),
//         ]),
//         const SizedBox(height: 12),
//         ClipRRect(
//           borderRadius: BorderRadius.circular(8),
//           child: LinearProgressIndicator(
//             value: pct, minHeight: 10,
//             backgroundColor: isDark ? Colors.white12 : Colors.grey.shade100,
//             valueColor: AlwaysStoppedAnimation(barColor),
//           ),
//         ),
//         const SizedBox(height: 10),
//         Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
//           RichText(text: TextSpan(children: [
//             TextSpan(
//               text: _caloriesEaten.toStringAsFixed(0),
//               style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold,
//                   color: barColor),
//             ),
//             TextSpan(
//               text: ' / ${target.toStringAsFixed(0)} kcal',
//               style: TextStyle(fontSize: 13, color: Colors.grey,
//                   fontFamily: DefaultTextStyle.of(context).style.fontFamily),
//             ),
//           ])),
//           Text('${(pct * 100).toStringAsFixed(0)}%',
//               style: TextStyle(fontSize: 13, color: barColor,
//                   fontWeight: FontWeight.bold)),
//         ]),
//         const SizedBox(height: 10),
//         Row(children: [
//           _pill('P', _proteinEaten, Colors.blueAccent),
//           const SizedBox(width: 8),
//           _pill('C', _carbsEaten,   Colors.orangeAccent),
//           const SizedBox(width: 8),
//           _pill('F', _fatEaten,     Colors.pinkAccent),
//         ]),
//       ]),
//     );
//   }

//   Widget _pill(String label, double val, Color color) => Container(
//         padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
//         decoration: BoxDecoration(
//           color: color.withValues(alpha: 0.10),
//           borderRadius: BorderRadius.circular(8),
//         ),
//         child: Text('$label ${val.toStringAsFixed(0)}g',
//             style: TextStyle(fontSize: 11, color: color,
//                 fontWeight: FontWeight.w600)),
//       );

//   Widget _plannedCard(bool isDark) {
//     final cal  = (_daily['calories']        ?? 0).toDouble();
//     final prot = (_daily['protein_g']       ?? 0).toDouble();
//     final carb = (_daily['carbohydrates_g'] ?? 0).toDouble();
//     final fat  = (_daily['fats_g']          ?? 0).toDouble();
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
//       decoration: BoxDecoration(
//         color: isDark ? const Color(0xFF2D3E2F) : const Color(0xFFE8F0E6),
//         borderRadius: BorderRadius.circular(14),
//         border: Border.all(color: const Color(0xFF2D6A4F).withValues(alpha: 0.2)),
//       ),
//       child: Row(children: [
//         const Icon(Icons.eco_rounded, color: Color(0xFF52B788), size: 16),
//         const SizedBox(width: 8),
//         Text('Plan total:',
//             style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
//                 color: isDark ? Colors.white70 : Colors.black54)),
//         const SizedBox(width: 8),
//         Text('${cal.toStringAsFixed(0)} kcal',
//             style: const TextStyle(fontSize: 12,
//                 color: Color(0xFF2D6A4F), fontWeight: FontWeight.bold)),
//         const Spacer(),
//         Text('P${prot.toStringAsFixed(0)}·C${carb.toStringAsFixed(0)}·F${fat.toStringAsFixed(0)}g',
//             style: const TextStyle(fontSize: 11, color: Colors.grey)),
//       ]),
//     );
//   }

//   Widget _mealCard(dynamic meal, int mealIdx, bool isDark) {
//     final mealName    = meal['meal_name']  as String? ?? '';
//     final totals      = meal['totals']     as Map<String, dynamic>? ?? {};
//     final foods       = meal['foods']      as List<dynamic>? ?? [];
//     final mealCal     = (totals['calories']        ?? 0).toDouble();
//     final mealProt    = (totals['protein_g']       ?? 0).toDouble();
//     final mealCarb    = (totals['carbohydrates_g'] ?? 0).toDouble();
//     final mealFat     = (totals['fats_g']          ?? 0).toDouble();
//     final checkedCount = List.generate(foods.length, (fi) => '${mealIdx}_$fi')
//         .where((k) => _checkedKeys.contains(k)).length;
//     final allDone = checkedCount == foods.length && foods.isNotEmpty;

//     return Container(
//       margin: const EdgeInsets.only(bottom: 16),
//       decoration: BoxDecoration(
//         color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
//         borderRadius: BorderRadius.circular(20),
//         border: allDone ? Border.all(
//             color: const Color(0xFF52B788).withValues(alpha: 0.6),
//             width: 1.5) : null,
//         boxShadow: isDark ? [] : [BoxShadow(
//             color: Colors.black.withValues(alpha: 0.04),
//             blurRadius: 10, offset: const Offset(0, 4))],
//       ),
//       child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//         Padding(
//           padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
//           child: Row(children: [
//             Container(
//               padding: const EdgeInsets.all(8),
//               decoration: BoxDecoration(
//                 color: allDone
//                     ? const Color(0xFF52B788).withValues(alpha: 0.2)
//                     : const Color(0xFF52B788).withValues(alpha: 0.10),
//                 borderRadius: BorderRadius.circular(10),
//               ),
//               child: Icon(_mealIcon(mealName),
//                   color: const Color(0xFF2D6A4F), size: 18),
//             ),
//             const SizedBox(width: 12),
//             Expanded(child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start, children: [
//               Text(mealName, style: TextStyle(fontWeight: FontWeight.bold,
//                   fontSize: 15,
//                   color: isDark ? Colors.white : Colors.black)),
//               if (checkedCount > 0 && !allDone)
//                 Text('$checkedCount of ${foods.length} eaten',
//                     style: const TextStyle(
//                         fontSize: 11, color: Color(0xFF52B788))),
//               if (allDone)
//                 const Text('All eaten ✓', style: TextStyle(
//                     fontSize: 11, color: Color(0xFF52B788),
//                     fontWeight: FontWeight.w600)),
//             ])),
//             Text('${mealCal.toStringAsFixed(0)} kcal',
//                 style: const TextStyle(color: Color(0xFF52B788),
//                     fontWeight: FontWeight.bold, fontSize: 13)),
//             const SizedBox(width: 8),
//             GestureDetector(
//               onTap: () => _showBreakdown(meal as Map<String, dynamic>, isDark),
//               child: Container(
//                 padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
//                 decoration: BoxDecoration(
//                   color: Colors.blueAccent.withValues(alpha: 0.08),
//                   borderRadius: BorderRadius.circular(8),
//                   border: Border.all(
//                       color: Colors.blueAccent.withValues(alpha: 0.3)),
//                 ),
//                 child: const Text('Breakdown',
//                     style: TextStyle(fontSize: 10, color: Colors.blueAccent,
//                         fontWeight: FontWeight.w600)),
//               ),
//             ),
//           ]),
//         ),
//         Divider(height: 1,
//             color: isDark ? Colors.white10 : Colors.grey.shade100),
//         ...List.generate(foods.length, (fi) =>
//             _foodRow(foods[fi], mealIdx, fi,
//                 meal as Map<String, dynamic>, mealName, isDark)),
//         Padding(
//           padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
//           child: Row(children: [
//             _macroChip('P', mealProt, Colors.blueAccent,   isDark),
//             const SizedBox(width: 6),
//             _macroChip('C', mealCarb, Colors.orangeAccent, isDark),
//             const SizedBox(width: 6),
//             _macroChip('F', mealFat,  Colors.pinkAccent,   isDark),
//           ]),
//         ),
//       ]),
//     );
//   }

//   Widget _foodRow(dynamic food, int mealIdx, int foodIdx,
//       Map<String, dynamic> meal, String mealName, bool isDark) {
//     final key     = '${mealIdx}_$foodIdx';
//     final checked = _checkedKeys.contains(key);
//     final name    = food['display_name'] as String? ?? '';
//     final serving = food['serving_label'] as String?
//         ?? '${food['serving_g'] ?? ''}g';
//     final cal     = ((food['calories'] ?? 0) as num).toDouble();

//     return InkWell(
//       onTap: () => _toggleFood(key, food as Map<String, dynamic>, mealName),
//       child: Padding(
//         padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
//         child: Row(children: [
//           AnimatedContainer(
//             duration: const Duration(milliseconds: 200),
//             width: 18, height: 18,
//             decoration: BoxDecoration(
//               shape: BoxShape.circle,
//               color: checked ? const Color(0xFF52B788) : Colors.transparent,
//               border: Border.all(
//                 color: checked
//                     ? const Color(0xFF52B788)
//                     : (isDark ? Colors.white30 : Colors.grey.shade300),
//                 width: 1.5,
//               ),
//             ),
//             child: checked
//                 ? const Icon(Icons.check, color: Colors.white, size: 11)
//                 : null,
//           ),
//           const SizedBox(width: 12),
//           Expanded(child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start, children: [
//             Text(name, style: TextStyle(
//                 fontSize: 13, fontWeight: FontWeight.w500,
//                 color: checked
//                     ? Colors.grey
//                     : (isDark ? Colors.white : Colors.black87),
//                 decoration: checked ? TextDecoration.lineThrough : null,
//                 decorationColor: Colors.grey)),
//             Text(serving, style: TextStyle(fontSize: 11,
//                 color: isDark ? Colors.white38 : Colors.grey.shade400)),
//           ])),
//           Text('${cal.toStringAsFixed(0)} kcal',
//               style: TextStyle(fontSize: 12,
//                   color: checked ? Colors.grey.shade400 : Colors.grey,
//                   fontWeight: FontWeight.w500)),
//           const SizedBox(width: 10),
//           GestureDetector(
//             onTap: () => _openSwap(
//               food: food as Map<String, dynamic>,
//               meal: meal, mealIndex: mealIdx, foodIndex: foodIdx,
//             ),
//             child: Container(
//               padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//               decoration: BoxDecoration(
//                 color: const Color(0xFF2D6A4F).withValues(alpha: 0.08),
//                 borderRadius: BorderRadius.circular(7),
//                 border: Border.all(
//                     color: const Color(0xFF52B788).withValues(alpha: 0.35)),
//               ),
//               child: const Row(mainAxisSize: MainAxisSize.min, children: [
//                 Icon(Icons.swap_horiz_rounded,
//                     size: 12, color: Color(0xFF2D6A4F)),
//                 SizedBox(width: 3),
//                 Text('Swap', style: TextStyle(fontSize: 10,
//                     color: Color(0xFF2D6A4F), fontWeight: FontWeight.w600)),
//               ]),
//             ),
//           ),
//         ]),
//       ),
//     );
//   }

//   Widget _macroChip(String label, double val, Color color, bool isDark) =>
//       Container(
//         padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
//         decoration: BoxDecoration(
//           color: color.withValues(alpha: 0.09),
//           borderRadius: BorderRadius.circular(16),
//         ),
//         child: Text('$label ${val.toStringAsFixed(0)}g',
//             style: TextStyle(fontSize: 10, color: color,
//                 fontWeight: FontWeight.w600)),
//       );

//   Widget _warningsCard(bool isDark) {
//     final warnings =
//         (_plan['disease_info']?['warnings'] as List?)?.cast<String>() ?? [];

//     // Assign a distinct friendly colour to each note so they feel
//     // like helpful tips rather than error messages.
//     final List<Map<String, dynamic>> palette = [
//       {
//         'bg':   const Color(0xFFE8F5E9),
//         'bgD':  const Color(0xFF1B3A2A),
//         'icon': const Color(0xFF2D6A4F),
//         'tag':  const Color(0xFF52B788),
//         'ic':   Icons.eco_rounded,
//       },
//       {
//         'bg':   const Color(0xFFE3F2FD),
//         'bgD':  const Color(0xFF1A2E3D),
//         'icon': const Color(0xFF1565C0),
//         'tag':  const Color(0xFF42A5F5),
//         'ic':   Icons.water_drop_rounded,
//       },
//       {
//         'bg':   const Color(0xFFFFF8E1),
//         'bgD':  const Color(0xFF3A2E10),
//         'icon': const Color(0xFFF9A825),
//         'tag':  const Color(0xFFFFCA28),
//         'ic':   Icons.wb_sunny_rounded,
//       },
//       {
//         'bg':   const Color(0xFFF3E5F5),
//         'bgD':  const Color(0xFF2D1B3D),
//         'icon': const Color(0xFF7B1FA2),
//         'tag':  const Color(0xFFBA68C8),
//         'ic':   Icons.favorite_rounded,
//       },
//       {
//         'bg':   const Color(0xFFE0F7FA),
//         'bgD':  const Color(0xFF0D2F35),
//         'icon': const Color(0xFF00838F),
//         'tag':  const Color(0xFF26C6DA),
//         'ic':   Icons.local_hospital_rounded,
//       },
//     ];

//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         const SizedBox(height: 24),

//         // ── Section header ────────────────────────────────────────────────
//         Row(children: [
//           Container(
//             padding: const EdgeInsets.all(7),
//             decoration: BoxDecoration(
//               color: const Color(0xFF2D6A4F).withValues(alpha: 0.12),
//               borderRadius: BorderRadius.circular(10),
//             ),
//             child: const Icon(Icons.health_and_safety_rounded,
//                 color: Color(0xFF2D6A4F), size: 18),
//           ),
//           const SizedBox(width: 10),
//           Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//             Text('Health Guidelines',
//                 style: TextStyle(
//                     fontSize: 15,
//                     fontWeight: FontWeight.bold,
//                     color: isDark ? Colors.white : const Color(0xFF1B4332))),
//             Text('Personalised for your conditions',
//                 style: TextStyle(
//                     fontSize: 11,
//                     color: isDark
//                         ? Colors.white38
//                         : const Color(0xFF2D6A4F).withValues(alpha: 0.7))),
//           ]),
//         ]),

//         const SizedBox(height: 12),

//         // ── One card per note ────────────────────────────────────────────
//         ...List.generate(warnings.length, (i) {
//           final p   = palette[i % palette.length];
//           final bg  = isDark
//               ? (p['bgD'] as Color)
//               : (p['bg'] as Color);
//           final col  = p['icon'] as Color;
//           final tag  = p['tag'] as Color;
//           final ic   = p['ic'] as IconData;
//           final text = warnings[i];

//           return Container(
//             margin: const EdgeInsets.only(bottom: 10),
//             decoration: BoxDecoration(
//               color: bg,
//               borderRadius: BorderRadius.circular(14),
//               border: Border.all(
//                   color: col.withValues(alpha: isDark ? 0.25 : 0.18)),
//               boxShadow: [
//                 BoxShadow(
//                   color: col.withValues(alpha: isDark ? 0.05 : 0.08),
//                   blurRadius: 6,
//                   offset: const Offset(0, 2),
//                 ),
//               ],
//             ),
//             child: Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
//               child: Row(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   // Icon badge
//                   Container(
//                     margin: const EdgeInsets.only(top: 1),
//                     padding: const EdgeInsets.all(7),
//                     decoration: BoxDecoration(
//                       color: col.withValues(alpha: 0.15),
//                       borderRadius: BorderRadius.circular(9),
//                     ),
//                     child: Icon(ic, size: 15, color: col),
//                   ),
//                   const SizedBox(width: 12),

//                   // Text
//                   Expanded(
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Container(
//                           padding: const EdgeInsets.symmetric(
//                               horizontal: 8, vertical: 2),
//                           decoration: BoxDecoration(
//                             color: tag.withValues(alpha: 0.18),
//                             borderRadius: BorderRadius.circular(6),
//                           ),
//                           child: Text('Tip ${i + 1}',
//                               style: TextStyle(
//                                   fontSize: 10,
//                                   fontWeight: FontWeight.w700,
//                                   color: col,
//                                   letterSpacing: 0.4)),
//                         ),
//                         const SizedBox(height: 5),
//                         Text(text,
//                             style: TextStyle(
//                                 fontSize: 12.5,
//                                 height: 1.45,
//                                 color: isDark
//                                     ? Colors.white70
//                                     : const Color(0xFF2D3142))),
//                       ],
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           );
//         }),

//         const SizedBox(height: 6),
//       ],
//     );
//   }

//   IconData _mealIcon(String n) {
//     final s = n.toLowerCase();
//     if (s.contains('breakfast')) return Icons.free_breakfast_outlined;
//     if (s.contains('lunch'))     return Icons.lunch_dining_outlined;
//     if (s.contains('dinner'))    return Icons.dinner_dining_outlined;
//     if (s.contains('snack'))     return Icons.apple_outlined;
//     if (s.contains('morning'))   return Icons.wb_sunny_outlined;
//     if (s.contains('afternoon')) return Icons.wb_cloudy_outlined;
//     return Icons.restaurant_outlined;
//   }
// }

// // ─────────────────────────────────────────────────────────────────────────────
// // BREAKDOWN SHEET
// // ─────────────────────────────────────────────────────────────────────────────
// class _BreakdownSheet extends StatelessWidget {
//   final Map<String, dynamic> meal;
//   final bool isDark;
//   const _BreakdownSheet({required this.meal, required this.isDark});

//   @override
//   Widget build(BuildContext context) {
//     final mealName = meal['meal_name'] as String? ?? '';
//     final totals   = meal['totals']   as Map<String, dynamic>? ?? {};
//     final foods    = meal['foods']    as List<dynamic>? ?? [];

//     return DraggableScrollableSheet(
//       initialChildSize: 0.75, minChildSize: 0.5, maxChildSize: 0.95,
//       builder: (_, ctrl) => Container(
//         decoration: BoxDecoration(
//           color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
//           borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
//         ),
//         child: Column(children: [
//           const SizedBox(height: 12),
//           Center(child: Container(width: 38, height: 4,
//               decoration: BoxDecoration(
//                   color: isDark ? Colors.white24 : Colors.grey[300],
//                   borderRadius: BorderRadius.circular(2)))),
//           const SizedBox(height: 14),
//           Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 20),
//             child: Row(children: [
//               Container(
//                 padding: const EdgeInsets.all(8),
//                 decoration: BoxDecoration(
//                   color: Colors.blueAccent.withValues(alpha: 0.1),
//                   borderRadius: BorderRadius.circular(10),
//                 ),
//                 child: const Icon(Icons.analytics_outlined,
//                     color: Colors.blueAccent, size: 20),
//               ),
//               const SizedBox(width: 12),
//               Expanded(child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start, children: [
//                 Text('Meal Breakdown', style: TextStyle(fontSize: 17,
//                     fontWeight: FontWeight.bold,
//                     color: isDark ? Colors.white : Colors.black)),
//                 Text(mealName,
//                     style: const TextStyle(color: Colors.grey, fontSize: 12)),
//               ])),
//             ]),
//           ),
//           const SizedBox(height: 10),
//           Divider(color: isDark ? Colors.white12 : Colors.grey.shade100),
//           Expanded(child: ListView(
//             controller: ctrl,
//             padding: const EdgeInsets.symmetric(horizontal: 18),
//             children: [
//               const SizedBox(height: 8),
//               ...foods.map((f) => _foodCard(f, isDark)),
//               const SizedBox(height: 10),
//               _totalCard(totals, isDark),
//               const SizedBox(height: 24),
//             ],
//           )),
//         ]),
//       ),
//     );
//   }

//   Widget _foodCard(dynamic food, bool isDark) {
//     final name   = food['display_name'] as String? ?? '';
//     final serv   = food['serving_label'] as String?
//         ?? '${food['serving_g'] ?? ''}g';
//     final cal    = ((food['calories']        ?? 0) as num).toDouble();
//     final prot   = ((food['protein_g']       ?? 0) as num).toDouble();
//     final carb   = ((food['carbohydrates_g'] ?? 0) as num).toDouble();
//     final fat    = ((food['fats_g']          ?? 0) as num).toDouble();
//     final fiber  = ((food['fiber_g']         ?? 0) as num).toDouble();
//     final sugar  = ((food['sugars_g']        ?? 0) as num).toDouble();
//     final sodium = ((food['sodium_mg']       ?? 0) as num).toDouble();

//     return Container(
//       margin: const EdgeInsets.only(bottom: 12),
//       padding: const EdgeInsets.all(14),
//       decoration: BoxDecoration(
//         color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.grey.shade50,
//         borderRadius: BorderRadius.circular(14),
//         border: Border.all(
//             color: isDark ? Colors.white10 : Colors.grey.shade200),
//       ),
//       child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//         Row(children: [
//           const Icon(Icons.restaurant_rounded, size: 14, color: Color(0xFF52B788)),
//           const SizedBox(width: 8),
//           Expanded(child: Text(name, style: TextStyle(fontSize: 13,
//               fontWeight: FontWeight.bold,
//               color: isDark ? Colors.white : Colors.black))),
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
//             decoration: BoxDecoration(
//               color: const Color(0xFF52B788).withValues(alpha: 0.12),
//               borderRadius: BorderRadius.circular(5),
//             ),
//             child: Text(serv, style: const TextStyle(fontSize: 10,
//                 color: Color(0xFF2D6A4F), fontWeight: FontWeight.w600)),
//           ),
//         ]),
//         const SizedBox(height: 10),
//         Center(child: Text('${cal.toStringAsFixed(0)} kcal',
//             style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900,
//                 color: Color(0xFF2D6A4F)))),
//         const SizedBox(height: 10),
//         Row(children: [
//           _cell('Protein', '${prot.toStringAsFixed(1)}g',  Colors.blueAccent,   isDark),
//           const SizedBox(width: 6),
//           _cell('Carbs',   '${carb.toStringAsFixed(1)}g',  Colors.orangeAccent, isDark),
//           const SizedBox(width: 6),
//           _cell('Fat',     '${fat.toStringAsFixed(1)}g',   Colors.pinkAccent,   isDark),
//         ]),
//         const SizedBox(height: 6),
//         Row(children: [
//           _cell('Fiber',  '${fiber.toStringAsFixed(1)}g',  Colors.teal,      isDark),
//           const SizedBox(width: 6),
//           _cell('Sugar',  '${sugar.toStringAsFixed(1)}g',  Colors.redAccent, isDark),
//           const SizedBox(width: 6),
//           _cell('Sodium', '${sodium.toStringAsFixed(0)}mg', Colors.purple,   isDark),
//         ]),
//       ]),
//     );
//   }

//   Widget _cell(String l, String v, Color c, bool isDark) =>
//       Expanded(child: Container(
//         padding: const EdgeInsets.symmetric(vertical: 7),
//         decoration: BoxDecoration(
//           color: c.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(8)),
//         child: Column(children: [
//           Text(v, style: TextStyle(fontSize: 12,
//               fontWeight: FontWeight.bold, color: c)),
//           Text(l, style: const TextStyle(fontSize: 9, color: Colors.grey)),
//         ]),
//       ));

//   Widget _totalCard(Map<String, dynamic> t, bool isDark) {
//     final cal    = ((t['calories']        ?? 0) as num).toDouble();
//     final prot   = ((t['protein_g']       ?? 0) as num).toDouble();
//     final carb   = ((t['carbohydrates_g'] ?? 0) as num).toDouble();
//     final fat    = ((t['fats_g']          ?? 0) as num).toDouble();
//     final fiber  = ((t['fiber_g']         ?? 0) as num).toDouble();
//     final sugar  = ((t['sugars_g']        ?? 0) as num).toDouble();
//     final sodium = ((t['sodium_mg']       ?? 0) as num).toDouble();

//     return Container(
//       padding: const EdgeInsets.all(14),
//       decoration: BoxDecoration(
//         color: isDark ? const Color(0xFF2D3E2F) : const Color(0xFFE8F0E6),
//         borderRadius: BorderRadius.circular(14),
//         border: Border.all(color: const Color(0xFF2D6A4F).withValues(alpha: 0.2)),
//       ),
//       child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//         const Text('Meal Total', style: TextStyle(fontWeight: FontWeight.bold,
//             fontSize: 13, color: Color(0xFF2D6A4F))),
//         const SizedBox(height: 10),
//         Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
//           _ti('Calories', '${cal.toStringAsFixed(0)}',  'kcal', const Color(0xFF52B788), isDark),
//           _ti('Protein',  '${prot.toStringAsFixed(0)}', 'g',    Colors.blueAccent,        isDark),
//           _ti('Carbs',    '${carb.toStringAsFixed(0)}', 'g',    Colors.orangeAccent,       isDark),
//           _ti('Fat',      '${fat.toStringAsFixed(0)}',  'g',    Colors.pinkAccent,         isDark),
//         ]),
//         const SizedBox(height: 8),
//         Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
//           _ti('Fiber',  '${fiber.toStringAsFixed(1)}',  'g',  Colors.teal,      isDark),
//           _ti('Sugar',  '${sugar.toStringAsFixed(1)}',  'g',  Colors.redAccent, isDark),
//           _ti('Sodium', '${sodium.toStringAsFixed(0)}', 'mg', Colors.purple,    isDark),
//           const SizedBox(width: 50),
//         ]),
//       ]),
//     );
//   }

//   Widget _ti(String l, String v, String u, Color c, bool isDark) =>
//       Column(children: [
//         Text(v, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold,
//             color: isDark ? Colors.white : Colors.black)),
//         Text(u, style: TextStyle(fontSize: 9, color: c)),
//         Text(l, style: const TextStyle(fontSize: 9, color: Colors.grey)),
//       ]);
// }

// // ─────────────────────────────────────────────────────────────────────────────
// // SWAP SHEET
// // ─────────────────────────────────────────────────────────────────────────────
// class _SwapSheet extends StatefulWidget {
//   final Map<String, dynamic> food;
//   final Map<String, dynamic> meal;
//   final List<String>         diseaseIds;
//   final String               goal;
//   final String               gender;
//   final double               bodyFatPct;
//   final Map<String, double>  otherTotals;
//   final Map<String, dynamic> mealThresholds;
//   final void Function(Map<String, dynamic>) onSwapConfirmed;

//   const _SwapSheet({
//     required this.food, required this.meal,
//     required this.diseaseIds, required this.goal,
//     required this.gender, required this.bodyFatPct,
//     required this.otherTotals, required this.mealThresholds,
//     required this.onSwapConfirmed,
//   });

//   @override
//   State<_SwapSheet> createState() => _SwapSheetState();
// }

// class _SwapSheetState extends State<_SwapSheet> {
//   bool _loading = true;
//   String? _error;
//   List<dynamic> _alternatives = [];

//   @override
//   void initState() { super.initState(); _fetch(); }

//   Future<void> _fetch() async {
//     setState(() { _loading = true; _error = null; });
//     try {
//       final foods        = (widget.meal['foods'] as List<dynamic>? ?? []);
//       final mealType     = widget.meal['meal_type'] as String? ?? 'any';
//       final currentFoods = foods.map((f) =>
//           (f['name'] as String? ?? '').toLowerCase()).toList();

//       final res = await http.post(
//         Uri.parse('${AppConfig.aiBaseUrl}/meals/swap'),
//         headers: {'Content-Type': 'application/json'},
//         body: jsonEncode({
//           'meal_name':               widget.food['name'] ?? '',
//           'slot_type':               mealType,
//           'disease_ids':             widget.diseaseIds,
//           'target_calories':         widget.food['calories'] ?? 0,
//           'macro_target': {
//             'protein_g':       widget.food['protein_g']       ?? 0,
//             'carbohydrates_g': widget.food['carbohydrates_g'] ?? 0,
//             'fats_g':          widget.food['fats_g']          ?? 0,
//           },
//           'current_meal_foods':      currentFoods,
//           'current_meal_totals':     widget.otherTotals,
//           'disease_meal_thresholds': widget.mealThresholds,
//           'body_fat_pct':            widget.bodyFatPct,
//           'gender':                  widget.gender,
//           'goal':                    widget.goal,
//           'top_n':                   8,
//         }),
//       ).timeout(const Duration(seconds: 15));

//       if (!mounted) return;
//       if (res.statusCode == 200) {
//         final data = jsonDecode(res.body) as Map<String, dynamic>;
//         setState(() {
//           _alternatives = (data['alternatives'] as List<dynamic>?) ?? [];
//           _loading = false;
//         });
//       } else {
//         setState(() { _loading = false; _error = 'Could not load alternatives.'; });
//       }
//     } catch (e) {
//       setState(() { _loading = false; _error = 'Connection failed: $e'; });
//     }
//   }

//   void _confirm(Map<String, dynamic> alt) {
//     Navigator.pop(context);
//     widget.onSwapConfirmed(alt);
//     ScaffoldMessenger.of(context).showSnackBar(SnackBar(
//       content: Text('Swapped to ${alt['display_name'] ?? alt['name'] ?? 'new item'}'),
//       backgroundColor: const Color(0xFF2D6A4F),
//       behavior: SnackBarBehavior.floating,
//     ));
//   }

//   @override
//   Widget build(BuildContext context) {
//     final isDark   = Theme.of(context).brightness == Brightness.dark;
//     final origName = widget.food['display_name'] as String?
//         ?? widget.food['name'] as String? ?? '';
//     final origCal  = ((widget.food['calories'] ?? 0) as num).toDouble();
//     final origServ = widget.food['serving_label'] as String?
//         ?? '${widget.food['serving_g'] ?? ''}g';

//     return DraggableScrollableSheet(
//       initialChildSize: 0.75, minChildSize: 0.5, maxChildSize: 0.95,
//       builder: (_, ctrl) => Container(
//         decoration: BoxDecoration(
//           color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
//           borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
//         ),
//         child: Column(children: [
//           const SizedBox(height: 12),
//           Center(child: Container(width: 38, height: 4,
//               decoration: BoxDecoration(
//                   color: isDark ? Colors.white24 : Colors.grey[300],
//                   borderRadius: BorderRadius.circular(2)))),
//           const SizedBox(height: 14),
//           Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 20),
//             child: Row(children: [
//               Container(
//                 padding: const EdgeInsets.all(8),
//                 decoration: BoxDecoration(
//                   color: const Color(0xFF2D6A4F).withValues(alpha: 0.1),
//                   borderRadius: BorderRadius.circular(10),
//                 ),
//                 child: const Icon(Icons.swap_horiz_rounded,
//                     color: Color(0xFF2D6A4F), size: 20),
//               ),
//               const SizedBox(width: 12),
//               Expanded(child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start, children: [
//                 Text('Swap Food', style: TextStyle(fontSize: 17,
//                     fontWeight: FontWeight.bold,
//                     color: isDark ? Colors.white : Colors.black)),
//                 Text('Replacing: $origName',
//                     style: const TextStyle(color: Colors.grey, fontSize: 11),
//                     maxLines: 1, overflow: TextOverflow.ellipsis),
//               ])),
//             ]),
//           ),
//           const SizedBox(height: 10),
//           Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 20),
//             child: Container(
//               width: double.infinity,
//               padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
//               decoration: BoxDecoration(
//                 color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.grey.shade50,
//                 borderRadius: BorderRadius.circular(10),
//                 border: Border.all(
//                     color: isDark ? Colors.white10 : Colors.grey.shade200),
//               ),
//               child: Row(children: [
//                 const Icon(Icons.restaurant_rounded, size: 13, color: Colors.grey),
//                 const SizedBox(width: 7),
//                 Expanded(child: Text('$origName  ·  $origServ',
//                     style: TextStyle(fontSize: 12,
//                         color: isDark ? Colors.white54 : Colors.grey))),
//                 Text('${origCal.toStringAsFixed(0)} kcal',
//                     style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold,
//                         color: isDark ? Colors.white54 : Colors.grey)),
//               ]),
//             ),
//           ),
//           const SizedBox(height: 6),
//           const Padding(
//             padding: EdgeInsets.symmetric(horizontal: 20),
//             child: Row(children: [
//               Icon(Icons.arrow_downward_rounded,
//                   size: 13, color: Color(0xFF52B788)),
//               SizedBox(width: 5),
//               Text('Choose a replacement',
//                   style: TextStyle(fontSize: 11, color: Color(0xFF2D6A4F),
//                       fontWeight: FontWeight.w600)),
//             ]),
//           ),
//           const SizedBox(height: 6),
//           Divider(color: isDark ? Colors.white12 : Colors.grey.shade100),
//           Expanded(
//             child: _loading
//                 ? const Center(child: Column(
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     children: [
//                       CircularProgressIndicator(
//                           color: Color(0xFF52B788), strokeWidth: 2),
//                       SizedBox(height: 14),
//                       Text('Finding best alternatives…',
//                           style: TextStyle(color: Colors.grey, fontSize: 13)),
//                     ]))
//                 : _error != null
//                     ? Center(child: Padding(
//                         padding: const EdgeInsets.all(30),
//                         child: Column(
//                             mainAxisAlignment: MainAxisAlignment.center,
//                             children: [
//                           const Icon(Icons.error_outline,
//                               color: Colors.grey, size: 44),
//                           const SizedBox(height: 14),
//                           Text(_error!, textAlign: TextAlign.center,
//                               style: const TextStyle(
//                                   color: Colors.grey, fontSize: 13)),
//                           const SizedBox(height: 18),
//                           ElevatedButton(
//                             onPressed: _fetch,
//                             style: ElevatedButton.styleFrom(
//                                 backgroundColor: const Color(0xFF2D6A4F)),
//                             child: const Text('Retry',
//                                 style: TextStyle(color: Colors.white))),
//                         ])))
//                     : _alternatives.isEmpty
//                         ? const Center(child: Text(
//                             'No alternatives found for this food.',
//                             style: TextStyle(color: Colors.grey)))
//                         : ListView.builder(
//                             controller: ctrl,
//                             padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
//                             itemCount: _alternatives.length,
//                             itemBuilder: (_, i) =>
//                                 _altCard(_alternatives[i], isDark),
//                           ),
//           ),
//         ]),
//       ),
//     );
//   }

//   Widget _altCard(dynamic alt, bool isDark) {
//     final name     = alt['display_name'] as String?
//         ?? (alt['name'] as String? ?? '').replaceAll('_', ' ')
//             .split(' ').map((w) => w.isEmpty ? '' :
//                 '${w[0].toUpperCase()}${w.substring(1)}').join(' ');
//     final serving  = alt['serving_label'] as String?
//         ?? '${alt['serving_g'] ?? ''}g';
//     final cal      = ((alt['calories']          ?? 0) as num).toDouble();
//     final prot     = ((alt['protein_g']         ?? 0) as num).toDouble();
//     final carb     = ((alt['carbohydrates_g']   ?? 0) as num).toDouble();
//     final fat      = ((alt['fats_g']            ?? 0) as num).toDouble();
//     final score    = ((alt['health_score']      ?? 0) as num).toDouble();
//     final matchPct = ((alt['calorie_match_pct'] ?? 0) as num).toDouble();
//     final isSafe   = alt['swap_safe'] != false;
//     final diff     = alt['macro_diff'] as Map<String, dynamic>? ?? {};
//     final calDiff  = ((diff['calories'] ?? 0) as num).toDouble();
//     final mc = matchPct >= 95 ? const Color(0xFF2D6A4F)
//         : matchPct >= 80 ? Colors.orange : Colors.red;

//     return Opacity(
//       opacity: isSafe ? 1.0 : 0.45,
//       child: GestureDetector(
//         onTap: isSafe ? () => _confirm(alt as Map<String, dynamic>) : null,
//         child: Container(
//           margin: const EdgeInsets.only(bottom: 10),
//           padding: const EdgeInsets.all(13),
//           decoration: BoxDecoration(
//             color: isDark ? const Color(0xFF252525) : Colors.white,
//             borderRadius: BorderRadius.circular(14),
//             border: Border.all(color: isSafe
//                 ? (isDark ? Colors.white12 : Colors.grey.shade200)
//                 : Colors.red.withValues(alpha: 0.3)),
//             boxShadow: isDark ? [] : [BoxShadow(
//                 color: Colors.black.withValues(alpha: 0.03),
//                 blurRadius: 5, offset: const Offset(0, 2))],
//           ),
//           child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//             Row(children: [
//               Expanded(child: Text(name, style: TextStyle(fontSize: 13,
//                   fontWeight: FontWeight.bold,
//                   color: isDark ? Colors.white : Colors.black))),
//               Container(
//                 padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
//                 decoration: BoxDecoration(
//                     color: mc.withValues(alpha: 0.12),
//                     borderRadius: BorderRadius.circular(5)),
//                 child: Text('${matchPct.toStringAsFixed(0)}%',
//                     style: TextStyle(fontSize: 10, color: mc,
//                         fontWeight: FontWeight.bold)),
//               ),
//               const SizedBox(width: 6),
//               Text('★${score.toStringAsFixed(1)}',
//                   style: const TextStyle(fontSize: 10,
//                       color: Color(0xFF52B788), fontWeight: FontWeight.w600)),
//             ]),
//             const SizedBox(height: 5),
//             Row(children: [
//               Text(serving, style: const TextStyle(fontSize: 11, color: Colors.grey)),
//               const SizedBox(width: 10),
//               Text('${cal.toStringAsFixed(0)} kcal',
//                   style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
//                       color: isDark ? Colors.white70 : Colors.black87)),
//               if (calDiff != 0) ...[
//                 const SizedBox(width: 5),
//                 Text(
//                   calDiff > 0 ? '+${calDiff.toStringAsFixed(0)}' : calDiff.toStringAsFixed(0),
//                   style: TextStyle(fontSize: 10,
//                       color: calDiff > 0 ? Colors.red : const Color(0xFF2D6A4F))),
//               ],
//             ]),
//             const SizedBox(height: 6),
//             Row(children: [
//               _mm('P', '${prot.toStringAsFixed(0)}g', Colors.blueAccent),
//               const SizedBox(width: 6),
//               _mm('C', '${carb.toStringAsFixed(0)}g', Colors.orangeAccent),
//               const SizedBox(width: 6),
//               _mm('F', '${fat.toStringAsFixed(0)}g',  Colors.pinkAccent),
//               const Spacer(),
//               if (!isSafe)
//                 Container(
//                   padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
//                   decoration: BoxDecoration(
//                     color: Colors.red.withValues(alpha: 0.1),
//                     borderRadius: BorderRadius.circular(5)),
//                   child: const Text('⚠ Limit exceeded',
//                       style: TextStyle(fontSize: 9, color: Colors.red)))
//               else
//                 Container(
//                   padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
//                   decoration: BoxDecoration(
//                     color: const Color(0xFF2D6A4F).withValues(alpha: 0.1),
//                     borderRadius: BorderRadius.circular(5)),
//                   child: const Row(mainAxisSize: MainAxisSize.min, children: [
//                     Icon(Icons.swap_horiz_rounded, size: 11,
//                         color: Color(0xFF2D6A4F)),
//                     SizedBox(width: 3),
//                     Text('Tap to swap', style: TextStyle(fontSize: 9,
//                         color: Color(0xFF2D6A4F),
//                         fontWeight: FontWeight.w600)),
//                   ])),
//             ]),
//             if (alt['new_meal_totals'] != null) ...[
//               const SizedBox(height: 6),
//               Container(
//                 padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
//                 decoration: BoxDecoration(
//                   color: isDark
//                       ? Colors.white.withValues(alpha: 0.03)
//                       : Colors.grey.shade50,
//                   borderRadius: BorderRadius.circular(7),
//                 ),
//                 child: Text(
//                   'New meal: ${((alt["new_meal_totals"]["calories"] ?? 0) as num).toStringAsFixed(0)} kcal'
//                   ' · P${((alt["new_meal_totals"]["protein_g"] ?? 0) as num).toStringAsFixed(0)}g'
//                   ' · C${((alt["new_meal_totals"]["carbohydrates_g"] ?? 0) as num).toStringAsFixed(0)}g'
//                   ' · F${((alt["new_meal_totals"]["fats_g"] ?? 0) as num).toStringAsFixed(0)}g',
//                   style: const TextStyle(fontSize: 10,
//                       fontWeight: FontWeight.w500, color: Colors.grey),
//                   overflow: TextOverflow.ellipsis,
//                 ),
//               ),
//             ],
//           ]),
//         ),
//       ),
//     );
//   }

//   Widget _mm(String l, String v, Color c) => Container(
//         padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
//         decoration: BoxDecoration(
//           color: c.withValues(alpha: 0.09),
//           borderRadius: BorderRadius.circular(5),
//         ),
//         child: Text('$l $v',
//             style: TextStyle(fontSize: 10, color: c,
//                 fontWeight: FontWeight.w600)),
//       );
// }









import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../config.dart';
import 'app_state.dart';

class MealsTab extends StatefulWidget {
  final VoidCallback onBackToHome;
  const MealsTab({super.key, required this.onBackToHome});

  @override
  State<MealsTab> createState() => _MealsTabState();
}

class _MealsTabState extends State<MealsTab> {
  bool   _isLoading = false;
  bool   _hasError  = false;
  String _errorMsg  = '';

  Map<String, dynamic> _plan       = {};
  final Set<String>    _checkedKeys = {};

  // Local intake mirrors — synced from server and pushed to AppState
  double _caloriesEaten = 0;
  double _proteinEaten  = 0;
  double _carbsEaten    = 0;
  double _fatEaten      = 0;

  // ── Date helper ────────────────────────────────────────────────────────────
  String _todayStr() {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, "0")}-${n.day.toString().padLeft(2, "0")}';
  }

  int _lastPlanVersion = 0;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final appState = context.read<AppState>();
    // Reload if plan was changed externally (e.g. profile edit reset it)
    if (appState.planVersion != _lastPlanVersion) {
      _lastPlanVersion = appState.planVersion;
      if (!_isLoading) _init();
    }
  }

  // ── INIT: load cached plan for today, restore today's checks ──────────────
  Future<void> _init() async {
    setState(() { _isLoading = true; _hasError = false; });

    final prefs  = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? '';

    if (userId.isEmpty) {
      setState(() {
        _isLoading = false; _hasError = true;
        _errorMsg  = 'User session not found. Please log in again.';
      });
      return;
    }

    final cached   = prefs.getString('cachedMealPlan')     ?? '';
    final planDate = prefs.getString('cachedMealPlanDate') ?? '';
    final today    = _todayStr();

    if (cached.isEmpty || planDate != today) {
      // No plan for today — clear stale cache and show empty view
      await prefs.remove('cachedMealPlan');
      await prefs.remove('cachedMealPlanDate');
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    // Plan is for today — load it
    final plan = jsonDecode(cached) as Map<String, dynamic>;

    // Restore today's checked state from server (BEFORE setting state)
    await _fetchAndRestoreIntake(userId);

    if (mounted) setState(() { _plan = plan; _isLoading = false; });
  }

  // ── Fetch today's intake from server and restore checks ───────────────────
  Future<void> _fetchAndRestoreIntake(String userId) async {
    try {
      final res = await http.get(
        Uri.parse('${AppConfig.baseUrl}/daily/today/$userId'),
      ).timeout(const Duration(seconds: 8));

      if (!mounted || res.statusCode != 200) return;
      final data    = jsonDecode(res.body) as Map<String, dynamic>;
      final checked = (data['checkedFoods'] as List<dynamic>?) ?? [];

      final keys = checked
          .map((f) => f['name'] as String? ?? '')
          .where((k) => k.contains('_'))
          .toSet();

      final cal  = (data['caloriesEaten'] ?? 0).toDouble();
      final prot = (data['proteinEaten']  ?? 0).toDouble();
      final carb = (data['carbsEaten']    ?? 0).toDouble();
      final fat  = (data['fatEaten']      ?? 0).toDouble();

      // Update local state
      _checkedKeys
        ..clear()
        ..addAll(keys);
      _caloriesEaten = cal;
      _proteinEaten  = prot;
      _carbsEaten    = carb;
      _fatEaten      = fat;

      // Push to AppState so home/progress tabs update immediately
      if (mounted) {
        context.read<AppState>().updateIntake(
          calories: cal, protein: prot, carbs: carb, fat: fat,
        );
      }
    } catch (_) {}
  }

  // ── PULL TO REFRESH on plan view: reload state, do NOT regenerate plan ─────
  Future<void> _onRefresh() async {
    final prefs  = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? '';
    if (userId.isEmpty) return;
    await _fetchAndRestoreIntake(userId);
    if (mounted) setState(() {}); // redraw with updated checks
  }

  // ── GENERATE PLAN: calls AI, saves to server + prefs ─────────────────────
  Future<void> _generatePlan() async {
    setState(() { _isLoading = true; _hasError = false; });

    // Clear everything
    _plan         = {};
    _checkedKeys.clear();
    _caloriesEaten = 0;
    _proteinEaten  = 0;
    _carbsEaten    = 0;
    _fatEaten      = 0;
    if (mounted) context.read<AppState>().resetIntake();

    final prefs  = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? '';

    if (userId.isEmpty) {
      setState(() {
        _isLoading = false; _hasError = true;
        _errorMsg  = 'User session not found. Please log in again.';
      });
      return;
    }

    try {
      final goal       = prefs.getString('fitnessGoal')   ?? 'maintain_weight';
      final dailyCal   = prefs.getDouble('dailyCalories') ?? 2000.0;
      final bmr        = prefs.getDouble('bmr')           ?? 1500.0;
      final leanMass   = prefs.getDouble('leanMassKg')    ?? 0.0;
      final bodyFat    = prefs.getDouble('bodyFatPct')    ?? 0.0;
      final gender     = prefs.getString('gender')        ?? 'male';
      final diseaseIds = prefs.getStringList('diseaseIds') ?? [];

      final now       = DateTime.now();
      final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays;
      final userHash  = userId.codeUnits.fold(0, (a, b) => a + b) % 1000;
      final seed      = (dayOfYear * 31 + userHash) % 100000;

      final aiRes = await http.post(
        Uri.parse('${AppConfig.aiBaseUrl}/meal-plan/generate'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'daily_calories': dailyCal, 'bmr': bmr,
          'lean_mass_kg': leanMass, 'body_fat_pct': bodyFat,
          'gender': gender, 'goal': goal,
          'disease_ids': diseaseIds, 'seed': seed,
        }),
      ).timeout(const Duration(seconds: 25));

      if (!mounted) return;

      if (aiRes.statusCode != 200) {
        setState(() {
          _isLoading = false; _hasError = true;
          _errorMsg  = 'AI server error. Make sure the Python server is running.';
        });
        return;
      }

      final plan    = jsonDecode(aiRes.body) as Map<String, dynamic>;
      final today   = _todayStr();

      await prefs.setString('cachedMealPlan',     aiRes.body);
      await prefs.setString('cachedMealPlanDate', today);

      // Save to MongoDB (fire and forget)
      http.post(
        Uri.parse('${AppConfig.baseUrl}/meal-plan/$userId'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'plan': plan, 'seed': seed, 'forceNew': false}),
      ).timeout(const Duration(seconds: 10))
          .catchError((e) => http.Response('', 500));

      if (!mounted) return;
      setState(() { _plan = plan; _isLoading = false; });

      // Notify home and progress tabs that the plan changed
      if (mounted) context.read<AppState>().triggerPlanChange();

    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false; _hasError = true;
        _errorMsg  = 'Connection failed. Check that both servers are running.';
      });
    }
  }

  // ── Toggle food checked/unchecked ─────────────────────────────────────────
  Future<void> _toggleFood(String key, Map<String, dynamic> food,
      String mealName) async {
    HapticFeedback.lightImpact();

    final nowChecked = !_checkedKeys.contains(key);
    setState(() {
      if (nowChecked) { _checkedKeys.add(key); }
      else            { _checkedKeys.remove(key); }
    });

    final prefs  = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? '';
    if (userId.isEmpty) return;

    // Build full checked list
    final checkedFoods = <Map<String, dynamic>>[];
    final meals = (_plan['meals'] as List<dynamic>?) ?? [];
    for (int mi = 0; mi < meals.length; mi++) {
      final mealFoods = (meals[mi]['foods'] as List<dynamic>?) ?? [];
      final mName     = meals[mi]['meal_name'] as String? ?? '';
      for (int fi = 0; fi < mealFoods.length; fi++) {
        if (_checkedKeys.contains('${mi}_$fi')) {
          final f = mealFoods[fi] as Map<String, dynamic>;
          checkedFoods.add({
            'name':            '${mi}_$fi',
            'display_name':    f['display_name']    ?? '',
            'meal_name':       mName,
            'calories':        f['calories']        ?? 0,
            'protein_g':       f['protein_g']       ?? 0,
            'carbohydrates_g': f['carbohydrates_g'] ?? 0,
            'fats_g':          f['fats_g']          ?? 0,
          });
        }
      }
    }

    // Plan targets for commitment score
    final dt = (_plan['daily_totals'] as Map<String, dynamic>?) ?? {};
    final planTargets = {
      'calories':  ((dt['calories']        ?? 0) as num).toDouble(),
      'protein_g': ((dt['protein_g']       ?? 0) as num).toDouble(),
      'carbs_g':   ((dt['carbohydrates_g'] ?? 0) as num).toDouble(),
      'fat_g':     ((dt['fats_g']          ?? 0) as num).toDouble(),
    };

    try {
      final res = await http.patch(
        Uri.parse('${AppConfig.baseUrl}/daily/intake/$userId'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'checkedFoods': checkedFoods,
          'planTargets':  planTargets,
        }),
      ).timeout(const Duration(seconds: 8));

      if (!mounted) return;
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final cal  = (data['caloriesEaten'] ?? 0).toDouble();
        final prot = (data['proteinEaten']  ?? 0).toDouble();
        final carb = (data['carbsEaten']    ?? 0).toDouble();
        final fat  = (data['fatEaten']      ?? 0).toDouble();

        setState(() {
          _caloriesEaten = cal;
          _proteinEaten  = prot;
          _carbsEaten    = carb;
          _fatEaten      = fat;
        });

        // Push to AppState → home/progress tabs update immediately
        if (mounted) {
          context.read<AppState>().updateIntake(
            calories: cal, protein: prot, carbs: carb, fat: fat,
          );
        }
      }
    } catch (_) {}
  }

  // ── Swap ──────────────────────────────────────────────────────────────────
  Future<void> _openSwap({
    required Map<String, dynamic> food,
    required Map<String, dynamic> meal,
    required int mealIndex,
    required int foodIndex,
  }) async {
    final prefs          = await SharedPreferences.getInstance();
    final diseaseIds     = prefs.getStringList('diseaseIds') ?? [];
    final goal           = prefs.getString('fitnessGoal')   ?? 'maintain_weight';
    final gender         = prefs.getString('gender')        ?? 'male';
    final bodyFat        = prefs.getDouble('bodyFatPct')    ?? 0.0;
    final mealThresholds = (_plan['meta']?['meal_thresholds']
        as Map<String, dynamic>?) ?? {};

    final foods       = (meal['foods'] as List<dynamic>? ?? []);
    final otherTotals = <String, double>{
      'carbohydrates_g': 0, 'sugars_g': 0,
      'sodium_mg': 0, 'fats_g': 0, 'calories': 0, 'protein_g': 0,
    };
    for (int i = 0; i < foods.length; i++) {
      if (i == foodIndex) continue;
      final f = foods[i] as Map<String, dynamic>;
      otherTotals['carbohydrates_g'] = otherTotals['carbohydrates_g']! + ((f['carbohydrates_g'] ?? 0) as num).toDouble();
      otherTotals['sugars_g']        = otherTotals['sugars_g']!        + ((f['sugars_g']        ?? 0) as num).toDouble();
      otherTotals['sodium_mg']       = otherTotals['sodium_mg']!       + ((f['sodium_mg']       ?? 0) as num).toDouble();
      otherTotals['fats_g']          = otherTotals['fats_g']!          + ((f['fats_g']          ?? 0) as num).toDouble();
      otherTotals['calories']        = otherTotals['calories']!        + ((f['calories']        ?? 0) as num).toDouble();
      otherTotals['protein_g']       = otherTotals['protein_g']!       + ((f['protein_g']       ?? 0) as num).toDouble();
    }

    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SwapSheet(
        food: food, meal: meal,
        diseaseIds: diseaseIds, goal: goal,
        gender: gender, bodyFatPct: bodyFat,
        otherTotals: otherTotals, mealThresholds: mealThresholds,
        onSwapConfirmed: (alt) => _applySwap(
          mealIndex: mealIndex, foodIndex: foodIndex, newFood: alt,
        ),
      ),
    );
  }

  Future<void> _applySwap({
    required int mealIndex,
    required int foodIndex,
    required Map<String, dynamic> newFood,
  }) async {
    final key = '${mealIndex}_$foodIndex';
    if (_checkedKeys.contains(key)) _checkedKeys.remove(key);

    setState(() {
      final meals = (_plan['meals'] as List<dynamic>);
      final foods = (meals[mealIndex]['foods'] as List<dynamic>);
      foods[foodIndex] = {
        'name':            newFood['name']            ?? '',
        'display_name':    newFood['display_name']    ?? '',
        'serving_g':       newFood['serving_g']       ?? 0,
        'serving_label':   newFood['serving_label']   ?? '',
        'calories':        newFood['calories']        ?? 0,
        'protein_g':       newFood['protein_g']       ?? 0,
        'carbohydrates_g': newFood['carbohydrates_g'] ?? 0,
        'fats_g':          newFood['fats_g']          ?? 0,
        'fiber_g':         newFood['fiber_g']         ?? 0,
        'sugars_g':        newFood['sugars_g']        ?? 0,
        'sodium_mg':       newFood['sodium_mg']       ?? 0,
      };
      double cal=0, prot=0, carb=0, fat=0, fiber=0, sugar=0, sodium=0;
      for (final f in foods) {
        cal    += ((f['calories']        ?? 0) as num).toDouble();
        prot   += ((f['protein_g']       ?? 0) as num).toDouble();
        carb   += ((f['carbohydrates_g'] ?? 0) as num).toDouble();
        fat    += ((f['fats_g']          ?? 0) as num).toDouble();
        fiber  += ((f['fiber_g']         ?? 0) as num).toDouble();
        sugar  += ((f['sugars_g']        ?? 0) as num).toDouble();
        sodium += ((f['sodium_mg']       ?? 0) as num).toDouble();
      }
      meals[mealIndex]['totals'] = {
        'calories':        double.parse(cal.toStringAsFixed(1)),
        'protein_g':       double.parse(prot.toStringAsFixed(1)),
        'carbohydrates_g': double.parse(carb.toStringAsFixed(1)),
        'fats_g':          double.parse(fat.toStringAsFixed(1)),
        'fiber_g':         double.parse(fiber.toStringAsFixed(1)),
        'sugars_g':        double.parse(sugar.toStringAsFixed(1)),
        'sodium_mg':       double.parse(sodium.toStringAsFixed(1)),
      };
      double dcal=0, dprot=0, dcarb=0, dfat=0;
      for (final m in meals) {
        dcal  += ((m['totals']?['calories']        ?? 0) as num).toDouble();
        dprot += ((m['totals']?['protein_g']       ?? 0) as num).toDouble();
        dcarb += ((m['totals']?['carbohydrates_g'] ?? 0) as num).toDouble();
        dfat  += ((m['totals']?['fats_g']          ?? 0) as num).toDouble();
      }
      _plan['daily_totals'] = {
        'calories':        double.parse(dcal.toStringAsFixed(1)),
        'protein_g':       double.parse(dprot.toStringAsFixed(1)),
        'carbohydrates_g': double.parse(dcarb.toStringAsFixed(1)),
        'fats_g':          double.parse(dfat.toStringAsFixed(1)),
      };
    });

    final prefs  = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? '';
    await prefs.setString('cachedMealPlan', jsonEncode(_plan));
    if (userId.isNotEmpty) {
      http.post(
        Uri.parse('${AppConfig.baseUrl}/meal-plan/$userId'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'plan': _plan, 'seed': 0, 'forceNew': false}),
      ).timeout(const Duration(seconds: 8))
          .catchError((e) => http.Response('', 500));
    }
    // Notify home tab that plan totals changed
    if (mounted) context.read<AppState>().triggerPlanChange();
  }

  void _showBreakdown(Map<String, dynamic> meal, bool isDark) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _BreakdownSheet(meal: meal, isDark: isDark),
    );
  }

  List<dynamic> get _meals  => (_plan['meals']        as List<dynamic>?)         ?? [];
  Map<String, dynamic> get _daily => (_plan['daily_totals'] as Map<String, dynamic>?) ?? {};
  double get _dailyTarget   => (_daily['calories']    ?? 0).toDouble();

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0, centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new,
              color: isDark ? Colors.white : Colors.black, size: 20),
          onPressed: widget.onBackToHome,
        ),
        title: Text('Nutrigen Meals',
            style: TextStyle(
                color: isDark ? Colors.white : Colors.black,
                fontWeight: FontWeight.bold)),
      ),
      body: _isLoading
          ? _loadingView(isDark)
          : _hasError
              ? _errorView(isDark)
              : _meals.isEmpty
                  ? RefreshIndicator(
                      onRefresh: _generatePlan, // empty view: pull = generate
                      color: const Color(0xFF90A955),
                      child: _emptyView(isDark),
                    )
                  : RefreshIndicator(
                      onRefresh: _onRefresh,    // plan view: pull = reload state only
                      color: const Color(0xFF90A955),
                      child: _planView(isDark),
                    ),
    );
  }

  Widget _loadingView(bool isDark) => Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          CircularProgressIndicator(
              color: isDark ? Colors.white : Colors.black, strokeWidth: 3),
          const SizedBox(height: 24),
          Text('Generating your personalised plan…',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black)),
          const SizedBox(height: 6),
          const Text('Analysing your goals and health conditions',
              style: TextStyle(color: Colors.grey, fontSize: 13)),
        ]),
      );

  Widget _errorView(bool isDark) => Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.cloud_off_rounded, size: 64, color: Colors.grey),
            const SizedBox(height: 20),
            Text(_errorMsg, textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey, fontSize: 14)),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity, height: 52,
              child: ElevatedButton(
                onPressed: _generatePlan,
                style: ElevatedButton.styleFrom(
                    backgroundColor: isDark ? Colors.white : Colors.black,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14))),
                child: Text('Try Again',
                    style: TextStyle(color: isDark ? Colors.black : Colors.white,
                        fontWeight: FontWeight.bold)),
              ),
            ),
          ]),
        ),
      );

  Widget _emptyView(bool isDark) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: SizedBox(
          height: 650,
          child: Center(child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 30),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.05)
                      : const Color(0xFFF8F9FD),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.restaurant_menu_rounded,
                    size: 80, color: isDark ? Colors.white : Colors.black),
              ),
              const SizedBox(height: 28),
              Text('No active diet plan',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black)),
              const SizedBox(height: 10),
              const Text(
                'Your plan was cleared after updating your profile.\n'
                'Generate a new one based on your updated goals.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 14, height: 1.5),
              ),
              const SizedBox(height: 12),
              const Text(
                'Pull down to refresh or tap the button below.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF90A955), fontSize: 13,
                    fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 36),
              SizedBox(
                width: double.infinity, height: 56,
                child: ElevatedButton(
                  onPressed: _generatePlan,
                  style: ElevatedButton.styleFrom(
                      backgroundColor: isDark ? Colors.white : Colors.black,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14))),
                  child: Text('Generate My Diet Plan',
                      style: TextStyle(
                          color: isDark ? Colors.black : Colors.white,
                          fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ]),
          )),
        ),
      );

  Widget _planView(bool isDark) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _intakeCard(isDark),
          const SizedBox(height: 12),
          _plannedCard(isDark),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF90A955).withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: const Color(0xFF90A955).withValues(alpha: 0.2)),
            ),
            child: const Row(children: [
              Icon(Icons.touch_app_outlined, color: Color(0xFF4F772D), size: 16),
              SizedBox(width: 8),
              Expanded(child: Text(
                'Tap a food row to mark it as eaten · Pull down to sync',
                style: TextStyle(fontSize: 12, color: Color(0xFF4F772D),
                    fontWeight: FontWeight.w500),
              )),
            ]),
          ),
          const SizedBox(height: 20),
          Text('Your Meals Today',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : const Color(0xFF2D3142))),
          const SizedBox(height: 14),
          ...List.generate(_meals.length, (i) => _mealCard(_meals[i], i, isDark)),
          if ((_plan['disease_info']?['warnings'] as List?)?.isNotEmpty ?? false)
            _warningsCard(isDark),
          const SizedBox(height: 30),
        ]),
      );

  // ── Intake card ────────────────────────────────────────────────────────────
  Widget _intakeCard(bool isDark) {
    final target    = _dailyTarget > 0 ? _dailyTarget : 2000.0;
    final pct       = (_caloriesEaten / target).clamp(0.0, 1.0);
    final over      = _caloriesEaten > target;
    final barColor  = over ? Colors.red : const Color(0xFF90A955);
    final remaining = (target - _caloriesEaten).clamp(0.0, double.infinity);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: isDark ? [] : [BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.check_circle_outline,
              color: Color(0xFF90A955), size: 18),
          const SizedBox(width: 8),
          Text("Today's Intake",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14,
                  color: isDark ? Colors.white : Colors.black)),
          const Spacer(),
          Text(
            over
                ? 'Over by ${(_caloriesEaten - target).toStringAsFixed(0)} kcal'
                : '${remaining.toStringAsFixed(0)} kcal remaining',
            style: TextStyle(fontSize: 11, color: barColor,
                fontWeight: FontWeight.w600),
          ),
        ]),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: pct, minHeight: 10,
            backgroundColor: isDark ? Colors.white12 : Colors.grey.shade100,
            valueColor: AlwaysStoppedAnimation(barColor),
          ),
        ),
        const SizedBox(height: 10),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          RichText(text: TextSpan(children: [
            TextSpan(
              text: _caloriesEaten.toStringAsFixed(0),
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold,
                  color: barColor),
            ),
            TextSpan(
              text: ' / ${target.toStringAsFixed(0)} kcal',
              style: TextStyle(fontSize: 13, color: Colors.grey,
                  fontFamily: DefaultTextStyle.of(context).style.fontFamily),
            ),
          ])),
          Text('${(pct * 100).toStringAsFixed(0)}%',
              style: TextStyle(fontSize: 13, color: barColor,
                  fontWeight: FontWeight.bold)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          _pill('P', _proteinEaten, Colors.blueAccent),
          const SizedBox(width: 8),
          _pill('C', _carbsEaten,   Colors.orangeAccent),
          const SizedBox(width: 8),
          _pill('F', _fatEaten,     Colors.pinkAccent),
        ]),
      ]),
    );
  }

  Widget _pill(String label, double val, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text('$label ${val.toStringAsFixed(0)}g',
            style: TextStyle(fontSize: 11, color: color,
                fontWeight: FontWeight.w600)),
      );

  Widget _plannedCard(bool isDark) {
    final cal  = (_daily['calories']        ?? 0).toDouble();
    final prot = (_daily['protein_g']       ?? 0).toDouble();
    final carb = (_daily['carbohydrates_g'] ?? 0).toDouble();
    final fat  = (_daily['fats_g']          ?? 0).toDouble();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2D3E2F) : const Color(0xFFE8F0E6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF4F772D).withValues(alpha: 0.2)),
      ),
      child: Row(children: [
        const Icon(Icons.eco_rounded, color: Color(0xFF90A955), size: 16),
        const SizedBox(width: 8),
        Text('Plan total:',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : Colors.black54)),
        const SizedBox(width: 8),
        Text('${cal.toStringAsFixed(0)} kcal',
            style: const TextStyle(fontSize: 12,
                color: Color(0xFF4F772D), fontWeight: FontWeight.bold)),
        const Spacer(),
        Text('P${prot.toStringAsFixed(0)}·C${carb.toStringAsFixed(0)}·F${fat.toStringAsFixed(0)}g',
            style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ]),
    );
  }

  Widget _mealCard(dynamic meal, int mealIdx, bool isDark) {
    final mealName    = meal['meal_name']  as String? ?? '';
    final totals      = meal['totals']     as Map<String, dynamic>? ?? {};
    final foods       = meal['foods']      as List<dynamic>? ?? [];
    final mealCal     = (totals['calories']        ?? 0).toDouble();
    final mealProt    = (totals['protein_g']       ?? 0).toDouble();
    final mealCarb    = (totals['carbohydrates_g'] ?? 0).toDouble();
    final mealFat     = (totals['fats_g']          ?? 0).toDouble();
    final checkedCount = List.generate(foods.length, (fi) => '${mealIdx}_$fi')
        .where((k) => _checkedKeys.contains(k)).length;
    final allDone = checkedCount == foods.length && foods.isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: allDone ? Border.all(
            color: const Color(0xFF90A955).withValues(alpha: 0.6),
            width: 1.5) : null,
        boxShadow: isDark ? [] : [BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: allDone
                    ? const Color(0xFF90A955).withValues(alpha: 0.2)
                    : const Color(0xFF90A955).withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(_mealIcon(mealName),
                  color: const Color(0xFF4F772D), size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(mealName, style: TextStyle(fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: isDark ? Colors.white : Colors.black)),
              if (checkedCount > 0 && !allDone)
                Text('$checkedCount of ${foods.length} eaten',
                    style: const TextStyle(
                        fontSize: 11, color: Color(0xFF90A955))),
              if (allDone)
                const Text('All eaten ✓', style: TextStyle(
                    fontSize: 11, color: Color(0xFF90A955),
                    fontWeight: FontWeight.w600)),
            ])),
            Text('${mealCal.toStringAsFixed(0)} kcal',
                style: const TextStyle(color: Color(0xFF90A955),
                    fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => _showBreakdown(meal as Map<String, dynamic>, isDark),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.blueAccent.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: Colors.blueAccent.withValues(alpha: 0.3)),
                ),
                child: const Text('Breakdown',
                    style: TextStyle(fontSize: 10, color: Colors.blueAccent,
                        fontWeight: FontWeight.w600)),
              ),
            ),
          ]),
        ),
        Divider(height: 1,
            color: isDark ? Colors.white10 : Colors.grey.shade100),
        ...List.generate(foods.length, (fi) =>
            _foodRow(foods[fi], mealIdx, fi,
                meal as Map<String, dynamic>, mealName, isDark)),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(children: [
            _macroChip('P', mealProt, Colors.blueAccent,   isDark),
            const SizedBox(width: 6),
            _macroChip('C', mealCarb, Colors.orangeAccent, isDark),
            const SizedBox(width: 6),
            _macroChip('F', mealFat,  Colors.pinkAccent,   isDark),
          ]),
        ),
      ]),
    );
  }

  Widget _foodRow(dynamic food, int mealIdx, int foodIdx,
      Map<String, dynamic> meal, String mealName, bool isDark) {
    final key     = '${mealIdx}_$foodIdx';
    final checked = _checkedKeys.contains(key);
    final name    = food['display_name'] as String? ?? '';
    final serving = food['serving_label'] as String?
        ?? '${food['serving_g'] ?? ''}g';
    final cal     = ((food['calories'] ?? 0) as num).toDouble();

    return InkWell(
      onTap: () => _toggleFood(key, food as Map<String, dynamic>, mealName),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        child: Row(children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 18, height: 18,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: checked ? const Color(0xFF90A955) : Colors.transparent,
              border: Border.all(
                color: checked
                    ? const Color(0xFF90A955)
                    : (isDark ? Colors.white30 : Colors.grey.shade300),
                width: 1.5,
              ),
            ),
            child: checked
                ? const Icon(Icons.check, color: Colors.white, size: 11)
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w500,
                color: checked
                    ? Colors.grey
                    : (isDark ? Colors.white : Colors.black87),
                decoration: checked ? TextDecoration.lineThrough : null,
                decorationColor: Colors.grey)),
            Text(serving, style: TextStyle(fontSize: 11,
                color: isDark ? Colors.white38 : Colors.grey.shade400)),
          ])),
          Text('${cal.toStringAsFixed(0)} kcal',
              style: TextStyle(fontSize: 12,
                  color: checked ? Colors.grey.shade400 : Colors.grey,
                  fontWeight: FontWeight.w500)),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () => _openSwap(
              food: food as Map<String, dynamic>,
              meal: meal, mealIndex: mealIdx, foodIndex: foodIdx,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF4F772D).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                    color: const Color(0xFF90A955).withValues(alpha: 0.35)),
              ),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.swap_horiz_rounded,
                    size: 12, color: Color(0xFF4F772D)),
                SizedBox(width: 3),
                Text('Swap', style: TextStyle(fontSize: 10,
                    color: Color(0xFF4F772D), fontWeight: FontWeight.w600)),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _macroChip(String label, double val, Color color, bool isDark) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text('$label ${val.toStringAsFixed(0)}g',
            style: TextStyle(fontSize: 10, color: color,
                fontWeight: FontWeight.w600)),
      );

  Widget _warningsCard(bool isDark) {
    final warnings =
        (_plan['disease_info']?['warnings'] as List?)?.cast<String>() ?? [];

    // Five friendly colour themes — one per note, cycling
    final List<Map<String, dynamic>> palette = [
      {
        'bg':  const Color(0xFFE8F5E9),
        'bgD': const Color(0xFF1B3A2A),
        'col': const Color(0xFF2D6A4F),
        'tag': const Color(0xFF52B788),
        'ic':  Icons.eco_rounded,
      },
      {
        'bg':  const Color(0xFFE3F2FD),
        'bgD': const Color(0xFF1A2E3D),
        'col': const Color(0xFF1565C0),
        'tag': const Color(0xFF42A5F5),
        'ic':  Icons.water_drop_rounded,
      },
      {
        'bg':  const Color(0xFFFFF8E1),
        'bgD': const Color(0xFF3A2E10),
        'col': const Color(0xFFF9A825),
        'tag': const Color(0xFFFFCA28),
        'ic':  Icons.wb_sunny_rounded,
      },
      {
        'bg':  const Color(0xFFF3E5F5),
        'bgD': const Color(0xFF2D1B3D),
        'col': const Color(0xFF7B1FA2),
        'tag': const Color(0xFFBA68C8),
        'ic':  Icons.favorite_rounded,
      },
      {
        'bg':  const Color(0xFFE0F7FA),
        'bgD': const Color(0xFF0D2F35),
        'col': const Color(0xFF00838F),
        'tag': const Color(0xFF26C6DA),
        'ic':  Icons.local_hospital_rounded,
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),

        // ── Section header ────────────────────────────────────────────────
        Row(children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: const Color(0xFF2D6A4F).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.health_and_safety_rounded,
                color: Color(0xFF2D6A4F), size: 18),
          ),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Health Guidelines',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF1B4332))),
            Text('Personalised for your conditions',
                style: TextStyle(
                    fontSize: 11,
                    color: isDark
                        ? Colors.white38
                        : const Color(0xFF2D6A4F).withValues(alpha: 0.7))),
          ]),
        ]),

        const SizedBox(height: 12),

        // ── One card per note ─────────────────────────────────────────────
        ...List.generate(warnings.length, (i) {
          final p   = palette[i % palette.length];
          final bg  = isDark ? p['bgD'] as Color : p['bg'] as Color;
          final col = p['col'] as Color;
          final tag = p['tag'] as Color;
          final ic  = p['ic']  as IconData;

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: col.withValues(alpha: isDark ? 0.25 : 0.18)),
              boxShadow: [
                BoxShadow(
                  color: col.withValues(alpha: isDark ? 0.05 : 0.08),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Coloured icon badge
                  Container(
                    margin: const EdgeInsets.only(top: 1),
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: col.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(ic, size: 15, color: col),
                  ),
                  const SizedBox(width: 12),

                  // Label + text
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: tag.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text('Tip ${i + 1}',
                              style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: col,
                                  letterSpacing: 0.4)),
                        ),
                        const SizedBox(height: 5),
                        Text(warnings[i],
                            style: TextStyle(
                                fontSize: 12.5,
                                height: 1.45,
                                color: isDark
                                    ? Colors.white70
                                    : const Color(0xFF2D3142))),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),

        const SizedBox(height: 6),
      ],
    );
  }

  IconData _mealIcon(String n) {
    final s = n.toLowerCase();
    if (s.contains('breakfast')) return Icons.free_breakfast_outlined;
    if (s.contains('lunch'))     return Icons.lunch_dining_outlined;
    if (s.contains('dinner'))    return Icons.dinner_dining_outlined;
    if (s.contains('snack'))     return Icons.apple_outlined;
    if (s.contains('morning'))   return Icons.wb_sunny_outlined;
    if (s.contains('afternoon')) return Icons.wb_cloudy_outlined;
    return Icons.restaurant_outlined;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// BREAKDOWN SHEET
// ─────────────────────────────────────────────────────────────────────────────
class _BreakdownSheet extends StatelessWidget {
  final Map<String, dynamic> meal;
  final bool isDark;
  const _BreakdownSheet({required this.meal, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final mealName = meal['meal_name'] as String? ?? '';
    final totals   = meal['totals']   as Map<String, dynamic>? ?? {};
    final foods    = meal['foods']    as List<dynamic>? ?? [];

    return DraggableScrollableSheet(
      initialChildSize: 0.75, minChildSize: 0.5, maxChildSize: 0.95,
      builder: (_, ctrl) => Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: Column(children: [
          const SizedBox(height: 12),
          Center(child: Container(width: 38, height: 4,
              decoration: BoxDecoration(
                  color: isDark ? Colors.white24 : Colors.grey[300],
                  borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blueAccent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.analytics_outlined,
                    color: Colors.blueAccent, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Meal Breakdown', style: TextStyle(fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black)),
                Text(mealName,
                    style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ])),
            ]),
          ),
          const SizedBox(height: 10),
          Divider(color: isDark ? Colors.white12 : Colors.grey.shade100),
          Expanded(child: ListView(
            controller: ctrl,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            children: [
              const SizedBox(height: 8),
              ...foods.map((f) => _foodCard(f, isDark)),
              const SizedBox(height: 10),
              _totalCard(totals, isDark),
              const SizedBox(height: 24),
            ],
          )),
        ]),
      ),
    );
  }

  Widget _foodCard(dynamic food, bool isDark) {
    final name   = food['display_name'] as String? ?? '';
    final serv   = food['serving_label'] as String?
        ?? '${food['serving_g'] ?? ''}g';
    final cal    = ((food['calories']        ?? 0) as num).toDouble();
    final prot   = ((food['protein_g']       ?? 0) as num).toDouble();
    final carb   = ((food['carbohydrates_g'] ?? 0) as num).toDouble();
    final fat    = ((food['fats_g']          ?? 0) as num).toDouble();
    final fiber  = ((food['fiber_g']         ?? 0) as num).toDouble();
    final sugar  = ((food['sugars_g']        ?? 0) as num).toDouble();
    final sodium = ((food['sodium_mg']       ?? 0) as num).toDouble();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: isDark ? Colors.white10 : Colors.grey.shade200),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.restaurant_rounded, size: 14, color: Color(0xFF90A955)),
          const SizedBox(width: 8),
          Expanded(child: Text(name, style: TextStyle(fontSize: 13,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFF90A955).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(serv, style: const TextStyle(fontSize: 10,
                color: Color(0xFF4F772D), fontWeight: FontWeight.w600)),
          ),
        ]),
        const SizedBox(height: 10),
        Center(child: Text('${cal.toStringAsFixed(0)} kcal',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900,
                color: Color(0xFF4F772D)))),
        const SizedBox(height: 10),
        Row(children: [
          _cell('Protein', '${prot.toStringAsFixed(1)}g',  Colors.blueAccent,   isDark),
          const SizedBox(width: 6),
          _cell('Carbs',   '${carb.toStringAsFixed(1)}g',  Colors.orangeAccent, isDark),
          const SizedBox(width: 6),
          _cell('Fat',     '${fat.toStringAsFixed(1)}g',   Colors.pinkAccent,   isDark),
        ]),
        const SizedBox(height: 6),
        Row(children: [
          _cell('Fiber',  '${fiber.toStringAsFixed(1)}g',  Colors.teal,      isDark),
          const SizedBox(width: 6),
          _cell('Sugar',  '${sugar.toStringAsFixed(1)}g',  Colors.redAccent, isDark),
          const SizedBox(width: 6),
          _cell('Sodium', '${sodium.toStringAsFixed(0)}mg', Colors.purple,   isDark),
        ]),
      ]),
    );
  }

  Widget _cell(String l, String v, Color c, bool isDark) =>
      Expanded(child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7),
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(8)),
        child: Column(children: [
          Text(v, style: TextStyle(fontSize: 12,
              fontWeight: FontWeight.bold, color: c)),
          Text(l, style: const TextStyle(fontSize: 9, color: Colors.grey)),
        ]),
      ));

  Widget _totalCard(Map<String, dynamic> t, bool isDark) {
    final cal    = ((t['calories']        ?? 0) as num).toDouble();
    final prot   = ((t['protein_g']       ?? 0) as num).toDouble();
    final carb   = ((t['carbohydrates_g'] ?? 0) as num).toDouble();
    final fat    = ((t['fats_g']          ?? 0) as num).toDouble();
    final fiber  = ((t['fiber_g']         ?? 0) as num).toDouble();
    final sugar  = ((t['sugars_g']        ?? 0) as num).toDouble();
    final sodium = ((t['sodium_mg']       ?? 0) as num).toDouble();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2D3E2F) : const Color(0xFFE8F0E6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF4F772D).withValues(alpha: 0.2)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Meal Total', style: TextStyle(fontWeight: FontWeight.bold,
            fontSize: 13, color: Color(0xFF4F772D))),
        const SizedBox(height: 10),
        Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          _ti('Calories', '${cal.toStringAsFixed(0)}',  'kcal', const Color(0xFF90A955), isDark),
          _ti('Protein',  '${prot.toStringAsFixed(0)}', 'g',    Colors.blueAccent,        isDark),
          _ti('Carbs',    '${carb.toStringAsFixed(0)}', 'g',    Colors.orangeAccent,       isDark),
          _ti('Fat',      '${fat.toStringAsFixed(0)}',  'g',    Colors.pinkAccent,         isDark),
        ]),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          _ti('Fiber',  '${fiber.toStringAsFixed(1)}',  'g',  Colors.teal,      isDark),
          _ti('Sugar',  '${sugar.toStringAsFixed(1)}',  'g',  Colors.redAccent, isDark),
          _ti('Sodium', '${sodium.toStringAsFixed(0)}', 'mg', Colors.purple,    isDark),
          const SizedBox(width: 50),
        ]),
      ]),
    );
  }

  Widget _ti(String l, String v, String u, Color c, bool isDark) =>
      Column(children: [
        Text(v, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : Colors.black)),
        Text(u, style: TextStyle(fontSize: 9, color: c)),
        Text(l, style: const TextStyle(fontSize: 9, color: Colors.grey)),
      ]);
}

// ─────────────────────────────────────────────────────────────────────────────
// SWAP SHEET
// ─────────────────────────────────────────────────────────────────────────────
class _SwapSheet extends StatefulWidget {
  final Map<String, dynamic> food;
  final Map<String, dynamic> meal;
  final List<String>         diseaseIds;
  final String               goal;
  final String               gender;
  final double               bodyFatPct;
  final Map<String, double>  otherTotals;
  final Map<String, dynamic> mealThresholds;
  final void Function(Map<String, dynamic>) onSwapConfirmed;

  const _SwapSheet({
    required this.food, required this.meal,
    required this.diseaseIds, required this.goal,
    required this.gender, required this.bodyFatPct,
    required this.otherTotals, required this.mealThresholds,
    required this.onSwapConfirmed,
  });

  @override
  State<_SwapSheet> createState() => _SwapSheetState();
}

class _SwapSheetState extends State<_SwapSheet> {
  bool _loading = true;
  String? _error;
  List<dynamic> _alternatives = [];

  @override
  void initState() { super.initState(); _fetch(); }

  Future<void> _fetch() async {
    setState(() { _loading = true; _error = null; });
    try {
      final foods        = (widget.meal['foods'] as List<dynamic>? ?? []);
      final mealType     = widget.meal['meal_type'] as String? ?? 'any';
      final currentFoods = foods.map((f) =>
          (f['name'] as String? ?? '').toLowerCase()).toList();

      final res = await http.post(
        Uri.parse('${AppConfig.aiBaseUrl}/meals/swap'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'meal_name':               widget.food['name'] ?? '',
          'slot_type':               mealType,
          'disease_ids':             widget.diseaseIds,
          'target_calories':         widget.food['calories'] ?? 0,
          'macro_target': {
            'protein_g':       widget.food['protein_g']       ?? 0,
            'carbohydrates_g': widget.food['carbohydrates_g'] ?? 0,
            'fats_g':          widget.food['fats_g']          ?? 0,
          },
          'current_meal_foods':      currentFoods,
          'current_meal_totals':     widget.otherTotals,
          'disease_meal_thresholds': widget.mealThresholds,
          'body_fat_pct':            widget.bodyFatPct,
          'gender':                  widget.gender,
          'goal':                    widget.goal,
          'top_n':                   8,
        }),
      ).timeout(const Duration(seconds: 15));

      if (!mounted) return;
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        setState(() {
          _alternatives = (data['alternatives'] as List<dynamic>?) ?? [];
          _loading = false;
        });
      } else {
        setState(() { _loading = false; _error = 'Could not load alternatives.'; });
      }
    } catch (e) {
      setState(() { _loading = false; _error = 'Connection failed: $e'; });
    }
  }

  void _confirm(Map<String, dynamic> alt) {
    Navigator.pop(context);
    widget.onSwapConfirmed(alt);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Swapped to ${alt['display_name'] ?? alt['name'] ?? 'new item'}'),
      backgroundColor: const Color(0xFF4F772D),
      behavior: SnackBarBehavior.floating,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isDark   = Theme.of(context).brightness == Brightness.dark;
    final origName = widget.food['display_name'] as String?
        ?? widget.food['name'] as String? ?? '';
    final origCal  = ((widget.food['calories'] ?? 0) as num).toDouble();
    final origServ = widget.food['serving_label'] as String?
        ?? '${widget.food['serving_g'] ?? ''}g';

    return DraggableScrollableSheet(
      initialChildSize: 0.75, minChildSize: 0.5, maxChildSize: 0.95,
      builder: (_, ctrl) => Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: Column(children: [
          const SizedBox(height: 12),
          Center(child: Container(width: 38, height: 4,
              decoration: BoxDecoration(
                  color: isDark ? Colors.white24 : Colors.grey[300],
                  borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF4F772D).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.swap_horiz_rounded,
                    color: Color(0xFF4F772D), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Swap Food', style: TextStyle(fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black)),
                Text('Replacing: $origName',
                    style: const TextStyle(color: Colors.grey, fontSize: 11),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
              ])),
            ]),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.grey.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: isDark ? Colors.white10 : Colors.grey.shade200),
              ),
              child: Row(children: [
                const Icon(Icons.restaurant_rounded, size: 13, color: Colors.grey),
                const SizedBox(width: 7),
                Expanded(child: Text('$origName  ·  $origServ',
                    style: TextStyle(fontSize: 12,
                        color: isDark ? Colors.white54 : Colors.grey))),
                Text('${origCal.toStringAsFixed(0)} kcal',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white54 : Colors.grey)),
              ]),
            ),
          ),
          const SizedBox(height: 6),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              Icon(Icons.arrow_downward_rounded,
                  size: 13, color: Color(0xFF90A955)),
              SizedBox(width: 5),
              Text('Choose a replacement',
                  style: TextStyle(fontSize: 11, color: Color(0xFF4F772D),
                      fontWeight: FontWeight.w600)),
            ]),
          ),
          const SizedBox(height: 6),
          Divider(color: isDark ? Colors.white12 : Colors.grey.shade100),
          Expanded(
            child: _loading
                ? const Center(child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(
                          color: Color(0xFF90A955), strokeWidth: 2),
                      SizedBox(height: 14),
                      Text('Finding best alternatives…',
                          style: TextStyle(color: Colors.grey, fontSize: 13)),
                    ]))
                : _error != null
                    ? Center(child: Padding(
                        padding: const EdgeInsets.all(30),
                        child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                          const Icon(Icons.error_outline,
                              color: Colors.grey, size: 44),
                          const SizedBox(height: 14),
                          Text(_error!, textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: Colors.grey, fontSize: 13)),
                          const SizedBox(height: 18),
                          ElevatedButton(
                            onPressed: _fetch,
                            style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF4F772D)),
                            child: const Text('Retry',
                                style: TextStyle(color: Colors.white))),
                        ])))
                    : _alternatives.isEmpty
                        ? const Center(child: Text(
                            'No alternatives found for this food.',
                            style: TextStyle(color: Colors.grey)))
                        : ListView.builder(
                            controller: ctrl,
                            padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
                            itemCount: _alternatives.length,
                            itemBuilder: (_, i) =>
                                _altCard(_alternatives[i], isDark),
                          ),
          ),
        ]),
      ),
    );
  }

  Widget _altCard(dynamic alt, bool isDark) {
    final name     = alt['display_name'] as String?
        ?? (alt['name'] as String? ?? '').replaceAll('_', ' ')
            .split(' ').map((w) => w.isEmpty ? '' :
                '${w[0].toUpperCase()}${w.substring(1)}').join(' ');
    final serving  = alt['serving_label'] as String?
        ?? '${alt['serving_g'] ?? ''}g';
    final cal      = ((alt['calories']          ?? 0) as num).toDouble();
    final prot     = ((alt['protein_g']         ?? 0) as num).toDouble();
    final carb     = ((alt['carbohydrates_g']   ?? 0) as num).toDouble();
    final fat      = ((alt['fats_g']            ?? 0) as num).toDouble();
    final score    = ((alt['health_score']      ?? 0) as num).toDouble();
    final matchPct = ((alt['calorie_match_pct'] ?? 0) as num).toDouble();
    final isSafe   = alt['swap_safe'] != false;
    final diff     = alt['macro_diff'] as Map<String, dynamic>? ?? {};
    final calDiff  = ((diff['calories'] ?? 0) as num).toDouble();
    final mc = matchPct >= 95 ? const Color(0xFF4F772D)
        : matchPct >= 80 ? Colors.orange : Colors.red;

    return Opacity(
      opacity: isSafe ? 1.0 : 0.45,
      child: GestureDetector(
        onTap: isSafe ? () => _confirm(alt as Map<String, dynamic>) : null,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF252525) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: isSafe
                ? (isDark ? Colors.white12 : Colors.grey.shade200)
                : Colors.red.withValues(alpha: 0.3)),
            boxShadow: isDark ? [] : [BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 5, offset: const Offset(0, 2))],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(name, style: TextStyle(fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                    color: mc.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(5)),
                child: Text('${matchPct.toStringAsFixed(0)}%',
                    style: TextStyle(fontSize: 10, color: mc,
                        fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 6),
              Text('★${score.toStringAsFixed(1)}',
                  style: const TextStyle(fontSize: 10,
                      color: Color(0xFF90A955), fontWeight: FontWeight.w600)),
            ]),
            const SizedBox(height: 5),
            Row(children: [
              Text(serving, style: const TextStyle(fontSize: 11, color: Colors.grey)),
              const SizedBox(width: 10),
              Text('${cal.toStringAsFixed(0)} kcal',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white70 : Colors.black87)),
              if (calDiff != 0) ...[
                const SizedBox(width: 5),
                Text(
                  calDiff > 0 ? '+${calDiff.toStringAsFixed(0)}' : calDiff.toStringAsFixed(0),
                  style: TextStyle(fontSize: 10,
                      color: calDiff > 0 ? Colors.red : const Color(0xFF4F772D))),
              ],
            ]),
            const SizedBox(height: 6),
            Row(children: [
              _mm('P', '${prot.toStringAsFixed(0)}g', Colors.blueAccent),
              const SizedBox(width: 6),
              _mm('C', '${carb.toStringAsFixed(0)}g', Colors.orangeAccent),
              const SizedBox(width: 6),
              _mm('F', '${fat.toStringAsFixed(0)}g',  Colors.pinkAccent),
              const Spacer(),
              if (!isSafe)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(5)),
                  child: const Text('⚠ Limit exceeded',
                      style: TextStyle(fontSize: 9, color: Colors.red)))
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4F772D).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(5)),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.swap_horiz_rounded, size: 11,
                        color: Color(0xFF4F772D)),
                    SizedBox(width: 3),
                    Text('Tap to swap', style: TextStyle(fontSize: 9,
                        color: Color(0xFF4F772D),
                        fontWeight: FontWeight.w600)),
                  ])),
            ]),
            if (alt['new_meal_totals'] != null) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.03)
                      : Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  'New meal: ${((alt["new_meal_totals"]["calories"] ?? 0) as num).toStringAsFixed(0)} kcal'
                  ' · P${((alt["new_meal_totals"]["protein_g"] ?? 0) as num).toStringAsFixed(0)}g'
                  ' · C${((alt["new_meal_totals"]["carbohydrates_g"] ?? 0) as num).toStringAsFixed(0)}g'
                  ' · F${((alt["new_meal_totals"]["fats_g"] ?? 0) as num).toStringAsFixed(0)}g',
                  style: const TextStyle(fontSize: 10,
                      fontWeight: FontWeight.w500, color: Colors.grey),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _mm(String l, String v, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(5),
        ),
        child: Text('$l $v',
            style: TextStyle(fontSize: 10, color: c,
                fontWeight: FontWeight.w600)),
      );
}