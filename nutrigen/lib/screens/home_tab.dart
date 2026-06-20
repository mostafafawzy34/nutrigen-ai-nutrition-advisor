
// import 'package:flutter/material.dart';
// import 'dart:ui';
// import 'dart:convert';
// import 'package:http/http.dart' as http;
// import 'package:shared_preferences/shared_preferences.dart';
// import '../config.dart';
// import 'package:provider/provider.dart';
// import 'app_state.dart';
// import 'user_prefs_helper.dart';
// import 'package:flutter_local_notifications/flutter_local_notifications.dart';
// import 'package:intl/intl.dart';

// // ─────────────────────────────────────────────────────────────────────────────
// // DATA MODELS
// // ─────────────────────────────────────────────────────────────────────────────

// class _HomeData {
//   final String userName;
//   final double dailyCalorieTarget;
//   final double proteinTarget;
//   final double carbsTarget;
//   final double fatTarget;
//   final double bmi;
//   final String bmiCategory;
//   final double bodyFatPct;
//   final double sleepHours;
//   final double waterLiters;
//   final List<_MealSlot> meals;
//   final double caloriesPlanned;
//   final double proteinPlanned;
//   final double carbsPlanned;
//   final double fatPlanned;

//   const _HomeData({
//     required this.userName,
//     this.dailyCalorieTarget = 0,
//     this.proteinTarget = 0,
//     this.carbsTarget = 0,
//     this.fatTarget = 0,
//     this.bmi = 0,
//     this.bmiCategory = '',
//     this.bodyFatPct = 0,
//     this.sleepHours = 0,
//     this.waterLiters = 0,
//     this.meals = const [],
//     this.caloriesPlanned = 0,
//     this.proteinPlanned = 0,
//     this.carbsPlanned = 0,
//     this.fatPlanned = 0,
//   });
// }

// class _MealSlot {
//   final String mealName;
//   final double calories;
//   final List<String> foodNames;

//   const _MealSlot({
//     required this.mealName,
//     required this.calories,
//     required this.foodNames,
//   });
// }

// // ─────────────────────────────────────────────────────────────────────────────
// // HOME TAB
// // ─────────────────────────────────────────────────────────────────────────────

// // ── Notification plugin ───────────────────────────────────────────────────────
// final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
//     FlutterLocalNotificationsPlugin();

// Future<void> initNotifications() async {
//   const ios     = DarwinInitializationSettings(
//     requestAlertPermission: true,
//     requestBadgePermission: true,
//     requestSoundPermission: true,
//   );
//   const android = AndroidInitializationSettings('@mipmap/ic_launcher');
//   const init    = InitializationSettings(android: android, iOS: ios);
//   await flutterLocalNotificationsPlugin.initialize(init);
// }

// Future<void> showTipNotification(String tip) async {
//   const details = NotificationDetails(
//     iOS: DarwinNotificationDetails(
//         presentAlert: true, presentBadge: true, presentSound: true),
//     android: AndroidNotificationDetails(
//       'nutrigen_tips', 'Daily Tips',
//       channelDescription: 'Personalised daily health tips from Nutrigen AI',
//       importance: Importance.high, priority: Priority.high,
//     ),
//   );
//   await flutterLocalNotificationsPlugin.show(
//       0, '💡 Nutrigen Daily Tip', tip, details);
// }

// class HomeTab extends StatefulWidget {
//   final VoidCallback onProfileClick;
//   final VoidCallback? onViewMealPlan;
//   const HomeTab({super.key, required this.onProfileClick, this.onViewMealPlan});

//   @override
//   State<HomeTab> createState() => _HomeTabState();
// }

// class _HomeTabState extends State<HomeTab> {
//   _HomeData _data = const _HomeData(userName: 'User');
//   bool _isLoading = true;
//   String? _errorMsg;

//   int _lastReloadCount  = 0;
//   int _lastVitalsVersion = 0;

//   @override
//   void initState() {
//     super.initState();
//     _loadAll();
//   }

//   @override
//   void didChangeDependencies() {
//     super.didChangeDependencies();
//     final appState = context.read<AppState>();
//     // Reload if vitals changed (follow-up saved) or general reload triggered
//     if (appState.vitalsVersion != _lastVitalsVersion ||
//         appState.reloadCount   != _lastReloadCount) {
//       _lastVitalsVersion = appState.vitalsVersion;
//       _lastReloadCount   = appState.reloadCount;
//       // Only reload if already initialised (not on first build)
//       if (!_isLoading) _loadAll();
//     }
//   }

//   // ── Master loader ──────────────────────────────────────────────────────────
//   Future<void> _loadAll() async {
//     setState(() { _isLoading = true; _errorMsg = null; });
//     try {
//       final prefs     = await SharedPreferences.getInstance();
//       final userId    = prefs.getString('userId')   ?? '';
//       final fullName  = prefs.getString('userName') ?? 'User';
//       final firstName = fullName.split(' ').first;

//       final results = await Future.wait([
//         _fetchUserProfile(userId),
//         _fetchDailyEntry(userId),
//       ]);

//       final profile = results[0];
//       final daily   = results[1];

//       // Use cached plan from MealsTab — no AI call on home load
//       final cached   = prefs.getString('cachedMealPlan');
//       final planDate = prefs.getString('cachedMealPlanDate') ?? '';
//       final now      = DateTime.now();
//       final todayStr = '${now.year}-${now.month.toString().padLeft(2, "0")}-${now.day.toString().padLeft(2, "0")}';
//       final planIsToday = planDate == todayStr;

//       final mealPlan    = (cached != null && planIsToday)
//           ? (jsonDecode(cached) as Map<String, dynamic>)
//           : <String, dynamic>{};
//       final dailyTotals = (mealPlan['daily_totals'] as Map<String, dynamic>?) ?? {};
//       final planCal     = (dailyTotals['calories'] ?? 0).toDouble();
//       final hasPlan     = planCal > 0;

//       final mealsList = ((mealPlan['meals'] as List<dynamic>?) ?? [])
//           .map((m) => _MealSlot(
//                 mealName:  m['meal_name'] as String? ?? '',
//                 calories:  ((m['totals']?['calories']) ?? 0).toDouble(),
//                 foodNames: ((m['foods'] as List<dynamic>?) ?? [])
//                     .map((f) => f['display_name']?.toString() ?? '')
//                     .toList(),
//               ))
//           .toList();

//       setState(() {
//         _data = _HomeData(
//           userName:           firstName,
//           dailyCalorieTarget: hasPlan ? planCal : 0,
//           proteinTarget:      hasPlan ? (dailyTotals['protein_g']       ?? 0).toDouble() : 0,
//           carbsTarget:        hasPlan ? (dailyTotals['carbohydrates_g'] ?? 0).toDouble() : 0,
//           fatTarget:          hasPlan ? (dailyTotals['fats_g']          ?? 0).toDouble() : 0,
//           bmi:           (profile['bmi']        ?? 0).toDouble(),
//           bmiCategory:    profile['bmiCategory'] as String? ?? '',
//           bodyFatPct:    (profile['bodyFatPct']  ?? 0).toDouble(),
//           sleepHours:    (daily['sleepDuration'] ?? 0).toDouble(),
//           waterLiters:   (daily['waterIntake']   ?? 0).toDouble(),
//           meals:          mealsList,
//           caloriesPlanned: hasPlan ? planCal                                  : 0,
//           proteinPlanned:  hasPlan ? (dailyTotals['protein_g']       ?? 0).toDouble() : 0,
//           carbsPlanned:    hasPlan ? (dailyTotals['carbohydrates_g'] ?? 0).toDouble() : 0,
//           fatPlanned:      hasPlan ? (dailyTotals['fats_g']          ?? 0).toDouble() : 0,
//         );
//         _isLoading = false;
//       });

//       // Seed AppState with today's intake
//       if (hasPlan && mounted) {
//         context.read<AppState>().updateIntake(
//           calories: hasPlan ? (daily['caloriesEaten'] ?? 0).toDouble() : 0,
//           protein:  hasPlan ? (daily['proteinEaten']  ?? 0).toDouble() : 0,
//           carbs:    hasPlan ? (daily['carbsEaten']    ?? 0).toDouble() : 0,
//           fat:      hasPlan ? (daily['fatEaten']      ?? 0).toDouble() : 0,
//         );
//       }
//     } catch (e) {
//       setState(() {
//         _isLoading = false;
//         _errorMsg  = 'Could not load data. Pull down to refresh.';
//       });
//     }
//   }

//   // ── Fetch user profile from MongoDB ───────────────────────────────────────
//   Future<Map<String, dynamic>> _fetchUserProfile(String userId) async {
//     if (userId.isEmpty) return {};
//     try {
//       final res = await http.get(
//         Uri.parse('${AppConfig.baseUrl}/user/$userId'),
//       ).timeout(const Duration(seconds: 10));
//       if (res.statusCode == 200) {
//         final user = jsonDecode(res.body) as Map<String, dynamic>;
//         final prefs = await SharedPreferences.getInstance();
//         await saveUserToPrefs(prefs, user);
//         return user;
//       }
//     } catch (_) {}
//     return {};
//   }

//   // ── Fetch today's daily entry ──────────────────────────────────────────────
//   Future<Map<String, dynamic>> _fetchDailyEntry(String userId) async {
//     if (userId.isEmpty) return {};
//     try {
//       final res = await http
//           .get(
//             Uri.parse('${AppConfig.baseUrl}/daily/latest/$userId'),
//           )
//           .timeout(const Duration(seconds: 10));
//       if (res.statusCode == 200) {
//         return jsonDecode(res.body) as Map<String, dynamic>;
//       }
//     } catch (_) {}
//     return {};
//   }

//   double _proteinPct(AppState s) {
//     if (_data.proteinTarget <= 0) return 0;
//     return (s.proteinEaten / _data.proteinTarget).clamp(0.0, 1.0);
//   }

//   double _carbsPct(AppState s) {
//     if (_data.carbsTarget <= 0) return 0;
//     return (s.carbsEaten / _data.carbsTarget).clamp(0.0, 1.0);
//   }

//   void _showDailyFollowUp() {
//     showModalBottomSheet(
//       context: context,
//       isScrollControlled: true,
//       backgroundColor: Colors.transparent,
//       builder: (_) => DailyFollowUpSheet(onSave: _loadAll),
//     );
//   }

//   // ── Build ──────────────────────────────────────────────────────────────────
//   @override
//   Widget build(BuildContext context) {
//     final isDark   = Theme.of(context).brightness == Brightness.dark;
//     final date     = DateFormat('EEEE, d MMMM').format(DateTime.now());
//     final appState = context.watch<AppState>();

//     return Scaffold(
//       backgroundColor: Theme.of(context).scaffoldBackgroundColor,
//       body: Stack(children: [
//         Positioned(
//           top: -50,
//           right: -50,
//           child: _blurOrb(
//             isDark
//                 ? const Color(0xFF4F772D).withValues(alpha: 0.05)
//                 : const Color(0xFF4F772D).withValues(alpha: 0.10),
//             250,
//           ),
//         ),
//         SafeArea(
//           child: _isLoading
//               ? const Center(child: CircularProgressIndicator())
//               : RefreshIndicator(
//                   onRefresh: _loadAll,
//                   child: SingleChildScrollView(
//                     physics: const AlwaysScrollableScrollPhysics(),
//                     padding: const EdgeInsets.symmetric(horizontal: 20),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         const SizedBox(height: 20),

//                         // ── Header ───────────────────────────────────────
//                         Row(
//                           mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                           children: [
//                             Column(
//                               crossAxisAlignment: CrossAxisAlignment.start,
//                               children: [
//                                 Text(date,
//                                     style: const TextStyle(
//                                         color: Colors.grey, fontSize: 14)),
//                                 Text('Hello, ${_data.userName}',
//                                     style: TextStyle(
//                                         color: isDark
//                                             ? Colors.white
//                                             : const Color(0xFF2D3142),
//                                         fontSize: 26,
//                                         fontWeight: FontWeight.bold)),
//                               ],
//                             ),
//                             GestureDetector(
//                               onTap: widget.onProfileClick,
//                               child: CircleAvatar(
//                                 backgroundColor:
//                                     isDark ? Colors.white10 : Colors.white,
//                                 child: Icon(Icons.person_rounded,
//                                     color: isDark
//                                         ? Colors.white
//                                         : const Color(0xFF2D3142)),
//                               ),
//                             ),
//                           ],
//                         ),

//                         if (_errorMsg != null) ...[
//                           const SizedBox(height: 12),
//                           _errorBanner(_errorMsg!, isDark),
//                         ],

//                         const SizedBox(height: 30),

//                         // ── Daily Progress ───────────────────────────────
//                         _glassCard(
//                           context: context,
//                           child: Column(children: [
//                             Text('Daily Progress',
//                                 style: TextStyle(
//                                     color: isDark
//                                         ? Colors.white70
//                                         : Colors.black54,
//                                     fontSize: 16,
//                                     fontWeight: FontWeight.w600)),
//                             const SizedBox(height: 25),
//                             Row(
//                               mainAxisAlignment: MainAxisAlignment.spaceAround,
//                               children: [
//                                 _progressCircle(
//                                     'Protein',
//                                     _proteinPct(appState),
//                                     '${appState.proteinEaten.toStringAsFixed(0)}g',
//                                     Colors.blueAccent,
//                                     isDark),
//                                 _mainCalories(isDark, appState),
//                                 _progressCircle(
//                                     'Carbs',
//                                     _carbsPct(appState),
//                                     '${appState.carbsEaten.toStringAsFixed(0)}g',
//                                     Colors.orangeAccent,
//                                     isDark),
//                               ],
//                             ),
//                             if (_data.dailyCalorieTarget > 0) ...[
//                               const SizedBox(height: 16),
//                               Text(
//                                 'Eaten  ${appState.caloriesEaten.toStringAsFixed(0)} / ${_data.dailyCalorieTarget.toStringAsFixed(0)} kcal'
//                                 '  ·  P ${appState.proteinEaten.toStringAsFixed(0)}/${_data.proteinTarget.toStringAsFixed(0)}g'
//                                 '  ·  C ${appState.carbsEaten.toStringAsFixed(0)}/${_data.carbsTarget.toStringAsFixed(0)}g',
//                                 style: const TextStyle(
//                                     color: Colors.grey, fontSize: 11),
//                                 textAlign: TextAlign.center,
//                               ),
//                             ],
//                           ]),
//                         ),

//                         const SizedBox(height: 35),

//                         // ── Quick Stats ──────────────────────────────────
//                         Text('Quick Stats',
//                             style: TextStyle(
//                                 color: isDark
//                                     ? Colors.white
//                                     : const Color(0xFF2D3142),
//                                 fontSize: 18,
//                                 fontWeight: FontWeight.bold)),
//                         const SizedBox(height: 15),
//                         SingleChildScrollView(
//                           scrollDirection: Axis.horizontal,
//                           child: Row(children: [
//                             _statTile(
//                                 'BMI',
//                                 _data.bmi > 0
//                                     ? _data.bmi.toStringAsFixed(1)
//                                     : '—',
//                                 Icons.monitor_weight_outlined,
//                                 const Color(0xFF4F772D),
//                                 isDark,
//                                 subtitle: _data.bmiCategory),
//                             _statTile(
//                                 'Body Fat',
//                                 _data.bodyFatPct > 0
//                                     ? '${_data.bodyFatPct.toStringAsFixed(1)}%'
//                                     : '—',
//                                 Icons.percent,
//                                 Colors.deepOrangeAccent,
//                                 isDark),
//                             _statTile(
//                                 'Water',
//                                 '${_data.waterLiters.toStringAsFixed(1)}L',
//                                 Icons.local_drink,
//                                 Colors.blue,
//                                 isDark),
//                             _statTile(
//                                 'Sleep',
//                                 '${_data.sleepHours.toStringAsFixed(1)}h',
//                                 Icons.bedtime,
//                                 Colors.purpleAccent,
//                                 isDark),
//                           ]),
//                         ),

//                         const SizedBox(height: 20),

//                         // ── Daily Follow-Up ──────────────────────────────
//                         _dailyActionCard(isDark),

//                         const SizedBox(height: 35),

//                         // ── Today's Meal Plan ────────────────────────────
//                         Text("Today's Meal Plan",
//                             style: TextStyle(
//                                 color: isDark
//                                     ? Colors.white
//                                     : const Color(0xFF2D3142),
//                                 fontSize: 18,
//                                 fontWeight: FontWeight.bold)),
//                         const SizedBox(height: 15),

//                         if (_data.meals.isEmpty)
//                           _emptyMealsCard(isDark)
//                         else
//                           ..._data.meals.map((m) => _mealSlotCard(m, isDark)),

//                         const SizedBox(height: 30),
//                       ],
//                     ),
//                   ),
//                 ),
//         ),
//       ]),
//     );
//   }

//   // ── UI helpers ─────────────────────────────────────────────────────────────

//   Widget _mainCalories(bool isDark, AppState appState) {
//     final remaining = (_data.dailyCalorieTarget - appState.caloriesEaten)
//         .clamp(0, double.infinity);
//     return Column(children: [
//       Text(
//         remaining > 0
//             ? remaining.toStringAsFixed(0)
//             : appState.caloriesEaten.toStringAsFixed(0),
//         style: TextStyle(
//             color: isDark ? Colors.white : const Color(0xFF2D3142),
//             fontSize: 42,
//             fontWeight: FontWeight.w900),
//       ),
//       Text(
//         remaining > 0 ? 'kcal left' : 'kcal today',
//         style: const TextStyle(
//             color: Color(0xFF90A955), fontWeight: FontWeight.bold),
//       ),
//     ]);
//   }

//   Widget _progressCircle(
//       String title, double pct, String val, Color accent, bool isDark) {
//     return Column(children: [
//       SizedBox(
//         height: 60,
//         width: 60,
//         child: CircularProgressIndicator(
//           value: pct,
//           strokeWidth: 6,
//           color: accent,
//           backgroundColor:
//               isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
//           strokeCap: StrokeCap.round,
//         ),
//       ),
//       const SizedBox(height: 10),
//       Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
//       Text(val,
//           style: TextStyle(
//               color: isDark ? Colors.white : const Color(0xFF2D3142),
//               fontWeight: FontWeight.bold)),
//     ]);
//   }

//   Widget _statTile(
//       String title, String value, IconData icon, Color color, bool isDark,
//       {String subtitle = ''}) {
//     return Container(
//       width: 130,
//       margin: const EdgeInsets.only(right: 15),
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//           color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
//           borderRadius: BorderRadius.circular(25)),
//       child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//         Icon(icon, color: color, size: 28),
//         const SizedBox(height: 16),
//         Text(value,
//             style: TextStyle(
//                 color: isDark ? Colors.white : const Color(0xFF2D3142),
//                 fontSize: 18,
//                 fontWeight: FontWeight.bold)),
//         Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
//         if (subtitle.isNotEmpty)
//           Text(subtitle,
//               style: TextStyle(
//                   color: color, fontSize: 10, fontWeight: FontWeight.w600)),
//       ]),
//     );
//   }

//   Widget _dailyActionCard(bool isDark) {
//     return GestureDetector(
//       onTap: _showDailyFollowUp,
//       child: Container(
//         padding: const EdgeInsets.all(20),
//         decoration: BoxDecoration(
//           color: isDark ? const Color(0xFF1E1E1E) : const Color(0xFFE8F0E6),
//           borderRadius: BorderRadius.circular(25),
//           border: Border.all(
//               color: const Color(0xFF4F772D).withValues(alpha: 0.1)),
//         ),
//         child: Row(children: [
//           const Icon(Icons.auto_awesome_rounded,
//               color: Color(0xFF90A955), size: 28),
//           const SizedBox(width: 15),
//           Expanded(
//             child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start, children: [
//               Text('Daily Follow-Up',
//                   style: TextStyle(
//                       color: isDark ? Colors.white : const Color(0xFF2D3142),
//                       fontWeight: FontWeight.bold,
//                       fontSize: 18)),
//               Text('Log your vitals for AI analysis',
//                   style: TextStyle(
//                       color: isDark ? Colors.white38 : Colors.black45,
//                       fontSize: 12)),
//             ]),
//           ),
//           const Icon(Icons.arrow_forward_ios,
//               color: Color(0xFF90A955), size: 14),
//         ]),
//       ),
//     );
//   }

//   Widget _mealSlotCard(_MealSlot meal, bool isDark) {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 12),
//       padding: const EdgeInsets.all(15),
//       decoration: BoxDecoration(
//           color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
//           borderRadius: BorderRadius.circular(20)),
//       child: Row(children: [
//         const Icon(Icons.circle, color: Color(0xFF4F772D), size: 10),
//         const SizedBox(width: 15),
//         Expanded(
//           child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start, children: [
//             Text(meal.mealName,
//                 style: TextStyle(
//                     fontWeight: FontWeight.bold,
//                     color: isDark ? Colors.white : Colors.black)),
//             if (meal.foodNames.isNotEmpty)
//               Text(
//                 meal.foodNames.join(' · '),
//                 style: const TextStyle(color: Colors.grey, fontSize: 12),
//                 maxLines: 1,
//                 overflow: TextOverflow.ellipsis,
//               ),
//           ]),
//         ),
//         Text('${meal.calories.toStringAsFixed(0)} kcal',
//             style: const TextStyle(
//                 color: Colors.grey, fontWeight: FontWeight.bold)),
//       ]),
//     );
//   }

//   Widget _emptyMealsCard(bool isDark) {
//     return Container(
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//           color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
//           borderRadius: BorderRadius.circular(20)),
//       child: Row(children: [
//         Icon(Icons.restaurant_menu,
//             color: isDark ? Colors.white38 : Colors.grey, size: 28),
//         const SizedBox(width: 15),
//         Expanded(
//           child: Text(
//             'Meal plan loading… Complete your profile to generate a plan.',
//             style: TextStyle(
//                 color: isDark ? Colors.white54 : Colors.grey, fontSize: 13),
//           ),
//         ),
//       ]),
//     );
//   }

//   Widget _errorBanner(String msg, bool isDark) {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
//       decoration: BoxDecoration(
//           color: Colors.orange.withValues(alpha: 0.12),
//           borderRadius: BorderRadius.circular(10),
//           border: Border.all(color: Colors.orange.withValues(alpha: 0.3))),
//       child: Row(children: [
//         const Icon(Icons.wifi_off, color: Colors.orange, size: 18),
//         const SizedBox(width: 10),
//         Expanded(
//           child: Text(msg,
//               style: const TextStyle(color: Colors.orange, fontSize: 12)),
//         ),
//       ]),
//     );
//   }

//   Widget _glassCard({required BuildContext context, required Widget child}) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;
//     return ClipRRect(
//       borderRadius: BorderRadius.circular(30),
//       child: BackdropFilter(
//         filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
//         child: Container(
//           padding: const EdgeInsets.all(25),
//           decoration: BoxDecoration(
//             color: isDark
//                 ? Colors.white.withValues(alpha: 0.05)
//                 : Colors.white.withValues(alpha: 0.4),
//             borderRadius: BorderRadius.circular(30),
//             border: Border.all(
//                 color: isDark
//                     ? Colors.white10
//                     : Colors.white.withValues(alpha: 0.5)),
//           ),
//           child: child,
//         ),
//       ),
//     );
//   }

//   Widget _blurOrb(Color color, double size) {
//     return Container(
//       width: size,
//       height: size,
//       decoration: BoxDecoration(color: color, shape: BoxShape.circle),
//     );
//   }
// }

// // ─────────────────────────────────────────────────────────────────────────────
// // DAILY FOLLOW-UP BOTTOM SHEET
// // ─────────────────────────────────────────────────────────────────────────────

// class DailyFollowUpSheet extends StatefulWidget {
//   final VoidCallback onSave;
//   const DailyFollowUpSheet({super.key, required this.onSave});

//   @override
//   State<DailyFollowUpSheet> createState() => _DailyFollowUpSheetState();
// }

// class _DailyFollowUpSheetState extends State<DailyFollowUpSheet> {
//   double _sleep = 7.0;
//   double _water = 1.5;
//   int _stressIdx = 2;
//   int _effortIdx = 2;
//   String _craving = 'None';
//   bool _saving = false;

//   final _emojis = ['😇', '😊', '😐', '😟', '😫'];

//   Future<void> _submit() async {
//     setState(() => _saving = true);
//     try {
//       final prefs = await SharedPreferences.getInstance();
//       final userId = prefs.getString('userId');

//       if (userId == null) {
//         if (mounted) {
//           _snack('No user session found. Please log in again.', error: true);
//         }
//         return;
//       }

//       final res = await http
//           .post(
//             Uri.parse('${AppConfig.baseUrl}/daily/add'),
//             headers: {'Content-Type': 'application/json'},
//             body: jsonEncode({
//               'user': userId,
//               'sleepDuration': _sleep,
//               'waterIntake': _water,
//               'stressLevel': _stressIdx + 1,
//               'physicalEffort': _effortIdx + 1,
//               'activeCravings': _craving,
//             }),
//           )
//           .timeout(const Duration(seconds: 10));

//       if (!mounted) return;

//       if (res.statusCode == 201) {
//         widget.onSave();
//         Navigator.pop(context);
//         _sendTipNotification(userId);
//         // Notify other tabs that vitals changed
//         if (context.mounted) {
//           context.read<AppState>().triggerVitalsChange();
//         }
//       } else {
//         _snack('Failed to save. Please try again.', error: true);
//       }
//     } catch (e) {
//       if (mounted) _snack('Connection error.', error: true);
//     } finally {
//       if (mounted) setState(() => _saving = false);
//     }
//   }

//   Future<void> _sendTipNotification(String userId) async {
//     try {
//       final prefs    = await SharedPreferences.getInstance();
//       final userName = prefs.getString('userName') ?? 'User';
//       final goal     = prefs.getString('fitnessGoal') ?? 'maintain_weight';
//       final tipRes   = await http.post(
//         Uri.parse('${AppConfig.baseUrl}/ai/tip'),
//         headers: {'Content-Type': 'application/json'},
//         body: jsonEncode({
//           'userName':    userName.split(' ').first,
//           'sleep':       _sleep,
//           'water':       _water,
//           'stress':      _stressIdx + 1,
//           'effort':      _effortIdx + 1,
//           'cravings':    _craving,
//           'fitnessGoal': goal,
//         }),
//       ).timeout(const Duration(seconds: 20));
//       if (tipRes.statusCode == 200) {
//         final data = jsonDecode(tipRes.body) as Map<String, dynamic>;
//         final tip  = data['tip'] as String? ?? '';
//         if (tip.isNotEmpty) await showTipNotification(tip);
//       }
//     } catch (e) {
//       debugPrint('Tip notification error: $e');
//     }
//   }

//   void _snack(String msg, {bool error = false}) {
//     ScaffoldMessenger.of(context).showSnackBar(SnackBar(
//       content: Text(msg),
//       backgroundColor: error ? Colors.redAccent : const Color(0xFF4F772D),
//     ));
//   }

//   @override
//   Widget build(BuildContext context) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;

//     return Container(
//       height: MediaQuery.of(context).size.height * 0.9,
//       padding: const EdgeInsets.all(25),
//       decoration: BoxDecoration(
//         color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
//         borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
//       ),
//       child: SingleChildScrollView(
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Center(
//               child: Container(
//                   width: 40,
//                   height: 4,
//                   color: isDark ? Colors.white24 : Colors.grey[300]),
//             ),
//             const SizedBox(height: 25),
//             Text('Daily Check-in',
//                 style: TextStyle(
//                     fontSize: 24,
//                     fontWeight: FontWeight.bold,
//                     color: isDark ? Colors.white : Colors.black)),
//             const SizedBox(height: 20),
//             _sheetHeader('Sleep Duration (Hours)',
//                 '${_sleep.toStringAsFixed(1)}h', isDark),
//             Slider(
//                 value: _sleep,
//                 min: 0,
//                 max: 12,
//                 divisions: 24,
//                 activeColor: const Color(0xFF4F772D),
//                 onChanged: (v) => setState(() => _sleep = v)),
//             _sheetHeader('Water Intake (Liters)',
//                 '${_water.toStringAsFixed(1)}L', isDark),
//             Slider(
//                 value: _water,
//                 min: 0,
//                 max: 5,
//                 divisions: 20,
//                 activeColor: Colors.blueAccent,
//                 onChanged: (v) => setState(() => _water = v)),
//             const SizedBox(height: 15),
//             Text('Stress Level',
//                 style: TextStyle(
//                     fontWeight: FontWeight.bold,
//                     fontSize: 16,
//                     color: isDark ? Colors.white : Colors.black)),
//             const SizedBox(height: 10),
//             Row(
//               mainAxisAlignment: MainAxisAlignment.spaceBetween,
//               children: List.generate(5, (i) {
//                 final sel = _stressIdx == i;
//                 return GestureDetector(
//                   onTap: () => setState(() => _stressIdx = i),
//                   child: Column(children: [
//                     Container(
//                       padding: const EdgeInsets.all(8),
//                       decoration: BoxDecoration(
//                         color: sel
//                             ? (isDark ? Colors.white24 : Colors.grey[200])
//                             : Colors.transparent,
//                         shape: BoxShape.circle,
//                       ),
//                       child: Text(_emojis[i],
//                           style: const TextStyle(fontSize: 24)),
//                     ),
//                     Text('${i + 1}',
//                         style: TextStyle(
//                             fontSize: 10,
//                             color: sel
//                                 ? (isDark ? Colors.white : const Color(0xFF4F772D))
//                                 : Colors.grey)),
//                   ]),
//                 );
//               }),
//             ),
//             const SizedBox(height: 20),
//             Text('Physical Effort',
//                 style: TextStyle(
//                     fontWeight: FontWeight.bold,
//                     fontSize: 16,
//                     color: isDark ? Colors.white : Colors.black)),
//             const SizedBox(height: 10),
//             Row(
//               mainAxisAlignment: MainAxisAlignment.spaceBetween,
//               children: List.generate(
//                   5,
//                   (i) => ChoiceChip(
//                         label: Text('${i + 1}',
//                             style: TextStyle(
//                                 color: isDark ? Colors.white : Colors.black)),
//                         selected: _effortIdx == i,
//                         selectedColor: isDark
//                             ? Colors.white.withValues(alpha: 0.2)
//                             : const Color(0xFF4F772D).withValues(alpha: 0.3),
//                         onSelected: (_) => setState(() => _effortIdx = i),
//                       )),
//             ),
//             const SizedBox(height: 20),
//             Text('Active Cravings',
//                 style: TextStyle(
//                     fontWeight: FontWeight.bold,
//                     fontSize: 16,
//                     color: isDark ? Colors.white : Colors.black)),
//             const SizedBox(height: 10),
//             Row(
//               children: ['Salt', 'Sugar', 'None']
//                   .map((opt) => Padding(
//                         padding: const EdgeInsets.only(right: 10),
//                         child: ChoiceChip(
//                           label: Text(opt,
//                               style: TextStyle(
//                                   color: isDark ? Colors.white : Colors.black)),
//                           selected: _craving == opt,
//                           selectedColor: isDark
//                               ? Colors.white.withValues(alpha: 0.2)
//                               : const Color(0xFF4F772D).withValues(alpha: 0.3),
//                           onSelected: (_) => setState(() => _craving = opt),
//                         ),
//                       ))
//                   .toList(),
//             ),
//             const SizedBox(height: 40),
//             SizedBox(
//               width: double.infinity,
//               child: ElevatedButton(
//                 style: ElevatedButton.styleFrom(
//                   backgroundColor: isDark ? Colors.white : Colors.black,
//                   padding: const EdgeInsets.symmetric(vertical: 18),
//                   shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(15)),
//                 ),
//                 onPressed: _saving ? null : _submit,
//                 child: _saving
//                     ? SizedBox(
//                         height: 20,
//                         width: 20,
//                         child: CircularProgressIndicator(
//                           strokeWidth: 2,
//                           color: isDark ? Colors.black : Colors.white,
//                         ))
//                     : Text('Save Entry',
//                         style: TextStyle(
//                             color: isDark ? Colors.black : Colors.white,
//                             fontWeight: FontWeight.bold)),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _sheetHeader(String title, String val, bool isDark) {
//     return Padding(
//       padding: const EdgeInsets.only(top: 15),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//         children: [
//           Text(title,
//               style: TextStyle(
//                   fontWeight: FontWeight.bold,
//                   fontSize: 16,
//                   color: isDark ? Colors.white : Colors.black)),
//           Text(val,
//               style: const TextStyle(
//                   color: Color(0xFF90A955), fontWeight: FontWeight.bold)),
//         ],
//       ),
//     );
//   }
// }
















// import 'package:flutter/material.dart';
// import 'dart:ui';
// import 'dart:async';
// import 'dart:convert';
// import 'package:http/http.dart' as http;
// import 'package:shared_preferences/shared_preferences.dart';
// import '../config.dart';
// import 'package:provider/provider.dart';
// import 'app_state.dart';
// import 'user_prefs_helper.dart';
// import 'package:flutter_local_notifications/flutter_local_notifications.dart';
// import 'package:intl/intl.dart';

// // ─────────────────────────────────────────────────────────────────────────────
// // DATA MODELS
// // ─────────────────────────────────────────────────────────────────────────────

// class _HomeData {
//   final String userName;
//   final double dailyCalorieTarget;
//   final double proteinTarget;
//   final double carbsTarget;
//   final double fatTarget;
//   final double bmi;
//   final String bmiCategory;
//   final double bodyFatPct;
//   final double sleepHours;
//   final double waterLiters;
//   final List<_MealSlot> meals;
//   final double caloriesPlanned;
//   final double proteinPlanned;
//   final double carbsPlanned;
//   final double fatPlanned;

//   const _HomeData({
//     required this.userName,
//     this.dailyCalorieTarget = 0,
//     this.proteinTarget = 0,
//     this.carbsTarget = 0,
//     this.fatTarget = 0,
//     this.bmi = 0,
//     this.bmiCategory = '',
//     this.bodyFatPct = 0,
//     this.sleepHours = 0,
//     this.waterLiters = 0,
//     this.meals = const [],
//     this.caloriesPlanned = 0,
//     this.proteinPlanned = 0,
//     this.carbsPlanned = 0,
//     this.fatPlanned = 0,
//   });
// }

// class _MealSlot {
//   final String mealName;
//   final double calories;
//   final List<String> foodNames;

//   const _MealSlot({
//     required this.mealName,
//     required this.calories,
//     required this.foodNames,
//   });
// }

// // ─────────────────────────────────────────────────────────────────────────────
// // HOME TAB
// // ─────────────────────────────────────────────────────────────────────────────

// // ── Notification plugin ───────────────────────────────────────────────────────
// final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
//     FlutterLocalNotificationsPlugin();

// Future<void> initNotifications() async {
//   const ios     = DarwinInitializationSettings(
//     requestAlertPermission: true,
//     requestBadgePermission: true,
//     requestSoundPermission: true,
//     // Show banner + sound even when app is in the foreground (iOS)
//     defaultPresentAlert: true,
//     defaultPresentBadge: true,
//     defaultPresentSound: true,
//   );
//   const android = AndroidInitializationSettings('@mipmap/ic_launcher');
//   const init    = InitializationSettings(android: android, iOS: ios);
//   await flutterLocalNotificationsPlugin.initialize(init);
// }

// Future<void> showTipNotification(String tip, {int notifId = 0}) async {
//   debugPrint('[NOTIF] showTipNotification called — id:' + notifId.toString() + ' tip:' + tip.substring(0, tip.length.clamp(0, 60)));
//   final details = NotificationDetails(
//     iOS: DarwinNotificationDetails(
//         presentAlert: true,
//         presentBadge: true,
//         presentSound: true,
//         presentBanner: true,   // required for foreground banner on iOS 14+
//         presentList:   true),  // show in notification centre while app is open
//     android: AndroidNotificationDetails(
//       'nutrigen_tips', 'Daily Tips',
//       channelDescription: 'Personalised daily health tips from Nutrigen AI',
//       importance: Importance.high, priority: Priority.high,
//       // Forces heads-up banner even when app is in the foreground (Android)
//       fullScreenIntent: false,
//       enableVibration: true,
//     ),
//   );
//   await flutterLocalNotificationsPlugin.show(
//       notifId, '💡 Nutrigen Daily Tip', tip, details);
// }

// // ── Tip drip scheduler ────────────────────────────────────────────────────────
// // Holds the active timer so it can be cancelled on re-submission.
// Timer? _tipDripTimer;

// /// Fires [tips] one per [intervalMinutes] minutes.
// /// Cancels any running schedule first so re-submissions start clean.
// /// Uses notification IDs 100–129 so tips stack instead of replacing each other.
// void scheduleTipDrip({
//   required List<String> tips,
//   int intervalMinutes = 1,
// }) {
//   debugPrint('[NOTIF] scheduleTipDrip called with ' + tips.length.toString() + ' tips, interval:' + intervalMinutes.toString() + 's');
//   _tipDripTimer?.cancel();
//   _tipDripTimer = null;
//   if (tips.isEmpty) return;

//   // Show first tip immediately
//   showTipNotification(tips[0], notifId: 100);
//   if (tips.length == 1) return;

//   int index = 1;
//   _tipDripTimer = Timer.periodic(Duration(seconds: intervalMinutes), (timer) {
//     if (index >= tips.length) {
//       timer.cancel();
//       _tipDripTimer = null;
//       return;
//     }
//     showTipNotification(tips[index], notifId: 100 + index);
//     index++;
//   });
// }

// class HomeTab extends StatefulWidget {
//   final VoidCallback onProfileClick;
//   final VoidCallback? onViewMealPlan;
//   const HomeTab({super.key, required this.onProfileClick, this.onViewMealPlan});

//   @override
//   State<HomeTab> createState() => _HomeTabState();
// }

// class _HomeTabState extends State<HomeTab> {
//   _HomeData _data = const _HomeData(userName: 'User');
//   bool _isLoading = true;
//   String? _errorMsg;

//   int _lastReloadCount  = 0;
//   int _lastVitalsVersion = 0;

//   @override
//   void initState() {
//     super.initState();
//     _loadAll();
//   }

//   @override
//   void didChangeDependencies() {
//     super.didChangeDependencies();
//     final appState = context.read<AppState>();
//     // Reload if vitals changed (follow-up saved) or general reload triggered
//     if (appState.vitalsVersion != _lastVitalsVersion ||
//         appState.reloadCount   != _lastReloadCount) {
//       _lastVitalsVersion = appState.vitalsVersion;
//       _lastReloadCount   = appState.reloadCount;
//       // Only reload if already initialised (not on first build)
//       if (!_isLoading) _loadAll();
//     }
//   }

//   // ── Master loader ──────────────────────────────────────────────────────────
//   Future<void> _loadAll() async {
//     setState(() { _isLoading = true; _errorMsg = null; });
//     try {
//       final prefs     = await SharedPreferences.getInstance();
//       final userId    = prefs.getString('userId')   ?? '';
//       final fullName  = prefs.getString('userName') ?? 'User';
//       final firstName = fullName.split(' ').first;

//       final results = await Future.wait([
//         _fetchUserProfile(userId),
//         _fetchDailyEntry(userId),
//       ]);

//       final profile = results[0];
//       final daily   = results[1];

//       // Use cached plan from MealsTab — no AI call on home load
//       final cached   = prefs.getString('cachedMealPlan');
//       final planDate = prefs.getString('cachedMealPlanDate') ?? '';
//       final now      = DateTime.now();
//       final todayStr = '${now.year}-${now.month.toString().padLeft(2, "0")}-${now.day.toString().padLeft(2, "0")}';
//       final planIsToday = planDate == todayStr;

//       final mealPlan    = (cached != null && planIsToday)
//           ? (jsonDecode(cached) as Map<String, dynamic>)
//           : <String, dynamic>{};
//       final dailyTotals = (mealPlan['daily_totals'] as Map<String, dynamic>?) ?? {};
//       final planCal     = (dailyTotals['calories'] ?? 0).toDouble();
//       final hasPlan     = planCal > 0;

//       final mealsList = ((mealPlan['meals'] as List<dynamic>?) ?? [])
//           .map((m) => _MealSlot(
//                 mealName:  m['meal_name'] as String? ?? '',
//                 calories:  ((m['totals']?['calories']) ?? 0).toDouble(),
//                 foodNames: ((m['foods'] as List<dynamic>?) ?? [])
//                     .map((f) => f['display_name']?.toString() ?? '')
//                     .toList(),
//               ))
//           .toList();

//       setState(() {
//         _data = _HomeData(
//           userName:           firstName,
//           dailyCalorieTarget: hasPlan ? planCal : 0,
//           proteinTarget:      hasPlan ? (dailyTotals['protein_g']       ?? 0).toDouble() : 0,
//           carbsTarget:        hasPlan ? (dailyTotals['carbohydrates_g'] ?? 0).toDouble() : 0,
//           fatTarget:          hasPlan ? (dailyTotals['fats_g']          ?? 0).toDouble() : 0,
//           bmi:           (profile['bmi']        ?? 0).toDouble(),
//           bmiCategory:    profile['bmiCategory'] as String? ?? '',
//           bodyFatPct:    (profile['bodyFatPct']  ?? 0).toDouble(),
//           sleepHours:    (daily['sleepDuration'] ?? 0).toDouble(),
//           waterLiters:   (daily['waterIntake']   ?? 0).toDouble(),
//           meals:          mealsList,
//           caloriesPlanned: hasPlan ? planCal                                  : 0,
//           proteinPlanned:  hasPlan ? (dailyTotals['protein_g']       ?? 0).toDouble() : 0,
//           carbsPlanned:    hasPlan ? (dailyTotals['carbohydrates_g'] ?? 0).toDouble() : 0,
//           fatPlanned:      hasPlan ? (dailyTotals['fats_g']          ?? 0).toDouble() : 0,
//         );
//         _isLoading = false;
//       });

//       // Seed AppState with today's intake
//       if (hasPlan && mounted) {
//         context.read<AppState>().updateIntake(
//           calories: hasPlan ? (daily['caloriesEaten'] ?? 0).toDouble() : 0,
//           protein:  hasPlan ? (daily['proteinEaten']  ?? 0).toDouble() : 0,
//           carbs:    hasPlan ? (daily['carbsEaten']    ?? 0).toDouble() : 0,
//           fat:      hasPlan ? (daily['fatEaten']      ?? 0).toDouble() : 0,
//         );
//       }
//     } catch (e) {
//       setState(() {
//         _isLoading = false;
//         _errorMsg  = 'Could not load data. Pull down to refresh.';
//       });
//     }
//   }

//   // ── Fetch user profile from MongoDB ───────────────────────────────────────
//   Future<Map<String, dynamic>> _fetchUserProfile(String userId) async {
//     if (userId.isEmpty) return {};
//     try {
//       final res = await http.get(
//         Uri.parse('${AppConfig.baseUrl}/user/$userId'),
//       ).timeout(const Duration(seconds: 10));
//       if (res.statusCode == 200) {
//         final user = jsonDecode(res.body) as Map<String, dynamic>;
//         final prefs = await SharedPreferences.getInstance();
//         await saveUserToPrefs(prefs, user);
//         return user;
//       }
//     } catch (_) {}
//     return {};
//   }

//   // ── Fetch today's daily entry ──────────────────────────────────────────────
//   Future<Map<String, dynamic>> _fetchDailyEntry(String userId) async {
//     if (userId.isEmpty) return {};
//     try {
//       final res = await http
//           .get(
//             Uri.parse('${AppConfig.baseUrl}/daily/latest/$userId'),
//           )
//           .timeout(const Duration(seconds: 10));
//       if (res.statusCode == 200) {
//         return jsonDecode(res.body) as Map<String, dynamic>;
//       }
//     } catch (_) {}
//     return {};
//   }

//   double _proteinPct(AppState s) {
//     if (_data.proteinTarget <= 0) return 0;
//     return (s.proteinEaten / _data.proteinTarget).clamp(0.0, 1.0);
//   }

//   double _carbsPct(AppState s) {
//     if (_data.carbsTarget <= 0) return 0;
//     return (s.carbsEaten / _data.carbsTarget).clamp(0.0, 1.0);
//   }

//   void _showDailyFollowUp() {
//     showModalBottomSheet(
//       context: context,
//       isScrollControlled: true,
//       backgroundColor: Colors.transparent,
//       builder: (_) => DailyFollowUpSheet(onSave: _loadAll),
//     );
//   }

//   // ── Build ──────────────────────────────────────────────────────────────────
//   @override
//   Widget build(BuildContext context) {
//     final isDark   = Theme.of(context).brightness == Brightness.dark;
//     final date     = DateFormat('EEEE, d MMMM').format(DateTime.now());
//     final appState = context.watch<AppState>();

//     return Scaffold(
//       backgroundColor: Theme.of(context).scaffoldBackgroundColor,
//       body: Stack(children: [
//         Positioned(
//           top: -50,
//           right: -50,
//           child: _blurOrb(
//             isDark
//                 ? const Color(0xFF4F772D).withValues(alpha: 0.05)
//                 : const Color(0xFF4F772D).withValues(alpha: 0.10),
//             250,
//           ),
//         ),
//         SafeArea(
//           child: _isLoading
//               ? const Center(child: CircularProgressIndicator())
//               : RefreshIndicator(
//                   onRefresh: _loadAll,
//                   child: SingleChildScrollView(
//                     physics: const AlwaysScrollableScrollPhysics(),
//                     padding: const EdgeInsets.symmetric(horizontal: 20),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         const SizedBox(height: 20),

//                         // ── Header ───────────────────────────────────────
//                         Row(
//                           mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                           children: [
//                             Column(
//                               crossAxisAlignment: CrossAxisAlignment.start,
//                               children: [
//                                 Text(date,
//                                     style: const TextStyle(
//                                         color: Colors.grey, fontSize: 14)),
//                                 Text('Hello, ${_data.userName}',
//                                     style: TextStyle(
//                                         color: isDark
//                                             ? Colors.white
//                                             : const Color(0xFF2D3142),
//                                         fontSize: 26,
//                                         fontWeight: FontWeight.bold)),
//                               ],
//                             ),
//                             GestureDetector(
//                               onTap: widget.onProfileClick,
//                               child: CircleAvatar(
//                                 backgroundColor:
//                                     isDark ? Colors.white10 : Colors.white,
//                                 child: Icon(Icons.person_rounded,
//                                     color: isDark
//                                         ? Colors.white
//                                         : const Color(0xFF2D3142)),
//                               ),
//                             ),
//                           ],
//                         ),

//                         if (_errorMsg != null) ...[
//                           const SizedBox(height: 12),
//                           _errorBanner(_errorMsg!, isDark),
//                         ],

//                         const SizedBox(height: 30),

//                         // ── Daily Progress ───────────────────────────────
//                         _glassCard(
//                           context: context,
//                           child: Column(children: [
//                             Text('Daily Progress',
//                                 style: TextStyle(
//                                     color: isDark
//                                         ? Colors.white70
//                                         : Colors.black54,
//                                     fontSize: 16,
//                                     fontWeight: FontWeight.w600)),
//                             const SizedBox(height: 25),
//                             Row(
//                               mainAxisAlignment: MainAxisAlignment.spaceAround,
//                               children: [
//                                 _progressCircle(
//                                     'Protein',
//                                     _proteinPct(appState),
//                                     '${appState.proteinEaten.toStringAsFixed(0)}g',
//                                     Colors.blueAccent,
//                                     isDark),
//                                 _mainCalories(isDark, appState),
//                                 _progressCircle(
//                                     'Carbs',
//                                     _carbsPct(appState),
//                                     '${appState.carbsEaten.toStringAsFixed(0)}g',
//                                     Colors.orangeAccent,
//                                     isDark),
//                               ],
//                             ),
//                             if (_data.dailyCalorieTarget > 0) ...[
//                               const SizedBox(height: 16),
//                               Text(
//                                 'Eaten  ${appState.caloriesEaten.toStringAsFixed(0)} / ${_data.dailyCalorieTarget.toStringAsFixed(0)} kcal'
//                                 '  ·  P ${appState.proteinEaten.toStringAsFixed(0)}/${_data.proteinTarget.toStringAsFixed(0)}g'
//                                 '  ·  C ${appState.carbsEaten.toStringAsFixed(0)}/${_data.carbsTarget.toStringAsFixed(0)}g',
//                                 style: const TextStyle(
//                                     color: Colors.grey, fontSize: 11),
//                                 textAlign: TextAlign.center,
//                               ),
//                             ],
//                           ]),
//                         ),

//                         const SizedBox(height: 35),

//                         // ── Quick Stats ──────────────────────────────────
//                         Text('Quick Stats',
//                             style: TextStyle(
//                                 color: isDark
//                                     ? Colors.white
//                                     : const Color(0xFF2D3142),
//                                 fontSize: 18,
//                                 fontWeight: FontWeight.bold)),
//                         const SizedBox(height: 15),
//                         SingleChildScrollView(
//                           scrollDirection: Axis.horizontal,
//                           child: Row(children: [
//                             _statTile(
//                                 'BMI',
//                                 _data.bmi > 0
//                                     ? _data.bmi.toStringAsFixed(1)
//                                     : '—',
//                                 Icons.monitor_weight_outlined,
//                                 const Color(0xFF4F772D),
//                                 isDark,
//                                 subtitle: _data.bmiCategory),
//                             _statTile(
//                                 'Body Fat',
//                                 _data.bodyFatPct > 0
//                                     ? '${_data.bodyFatPct.toStringAsFixed(1)}%'
//                                     : '—',
//                                 Icons.percent,
//                                 Colors.deepOrangeAccent,
//                                 isDark),
//                             _statTile(
//                                 'Water',
//                                 '${_data.waterLiters.toStringAsFixed(1)}L',
//                                 Icons.local_drink,
//                                 Colors.blue,
//                                 isDark),
//                             _statTile(
//                                 'Sleep',
//                                 '${_data.sleepHours.toStringAsFixed(1)}h',
//                                 Icons.bedtime,
//                                 Colors.purpleAccent,
//                                 isDark),
//                           ]),
//                         ),

//                         const SizedBox(height: 20),

//                         // ── Daily Follow-Up ──────────────────────────────
//                         _dailyActionCard(isDark),

//                         const SizedBox(height: 35),

//                         // ── Today's Meal Plan ────────────────────────────
//                         Text("Today's Meal Plan",
//                             style: TextStyle(
//                                 color: isDark
//                                     ? Colors.white
//                                     : const Color(0xFF2D3142),
//                                 fontSize: 18,
//                                 fontWeight: FontWeight.bold)),
//                         const SizedBox(height: 15),

//                         if (_data.meals.isEmpty)
//                           _emptyMealsCard(isDark)
//                         else
//                           ..._data.meals.map((m) => _mealSlotCard(m, isDark)),

//                         const SizedBox(height: 30),
//                       ],
//                     ),
//                   ),
//                 ),
//         ),
//       ]),
//     );
//   }

//   // ── UI helpers ─────────────────────────────────────────────────────────────

//   Widget _mainCalories(bool isDark, AppState appState) {
//     final remaining = (_data.dailyCalorieTarget - appState.caloriesEaten)
//         .clamp(0, double.infinity);
//     return Column(children: [
//       Text(
//         remaining > 0
//             ? remaining.toStringAsFixed(0)
//             : appState.caloriesEaten.toStringAsFixed(0),
//         style: TextStyle(
//             color: isDark ? Colors.white : const Color(0xFF2D3142),
//             fontSize: 42,
//             fontWeight: FontWeight.w900),
//       ),
//       Text(
//         remaining > 0 ? 'kcal left' : 'kcal today',
//         style: const TextStyle(
//             color: Color(0xFF90A955), fontWeight: FontWeight.bold),
//       ),
//     ]);
//   }

//   Widget _progressCircle(
//       String title, double pct, String val, Color accent, bool isDark) {
//     return Column(children: [
//       SizedBox(
//         height: 60,
//         width: 60,
//         child: CircularProgressIndicator(
//           value: pct,
//           strokeWidth: 6,
//           color: accent,
//           backgroundColor:
//               isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
//           strokeCap: StrokeCap.round,
//         ),
//       ),
//       const SizedBox(height: 10),
//       Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
//       Text(val,
//           style: TextStyle(
//               color: isDark ? Colors.white : const Color(0xFF2D3142),
//               fontWeight: FontWeight.bold)),
//     ]);
//   }

//   Widget _statTile(
//       String title, String value, IconData icon, Color color, bool isDark,
//       {String subtitle = ''}) {
//     return Container(
//       width: 130,
//       margin: const EdgeInsets.only(right: 15),
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//           color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
//           borderRadius: BorderRadius.circular(25)),
//       child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//         Icon(icon, color: color, size: 28),
//         const SizedBox(height: 16),
//         Text(value,
//             style: TextStyle(
//                 color: isDark ? Colors.white : const Color(0xFF2D3142),
//                 fontSize: 18,
//                 fontWeight: FontWeight.bold)),
//         Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
//         if (subtitle.isNotEmpty)
//           Text(subtitle,
//               style: TextStyle(
//                   color: color, fontSize: 10, fontWeight: FontWeight.w600)),
//       ]),
//     );
//   }

//   Widget _dailyActionCard(bool isDark) {
//     return GestureDetector(
//       onTap: _showDailyFollowUp,
//       child: Container(
//         padding: const EdgeInsets.all(20),
//         decoration: BoxDecoration(
//           color: isDark ? const Color(0xFF1E1E1E) : const Color(0xFFE8F0E6),
//           borderRadius: BorderRadius.circular(25),
//           border: Border.all(
//               color: const Color(0xFF4F772D).withValues(alpha: 0.1)),
//         ),
//         child: Row(children: [
//           const Icon(Icons.auto_awesome_rounded,
//               color: Color(0xFF90A955), size: 28),
//           const SizedBox(width: 15),
//           Expanded(
//             child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start, children: [
//               Text('Daily Follow-Up',
//                   style: TextStyle(
//                       color: isDark ? Colors.white : const Color(0xFF2D3142),
//                       fontWeight: FontWeight.bold,
//                       fontSize: 18)),
//               Text('Log your vitals for AI analysis',
//                   style: TextStyle(
//                       color: isDark ? Colors.white38 : Colors.black45,
//                       fontSize: 12)),
//             ]),
//           ),
//           const Icon(Icons.arrow_forward_ios,
//               color: Color(0xFF90A955), size: 14),
//         ]),
//       ),
//     );
//   }

//   Widget _mealSlotCard(_MealSlot meal, bool isDark) {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 12),
//       padding: const EdgeInsets.all(15),
//       decoration: BoxDecoration(
//           color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
//           borderRadius: BorderRadius.circular(20)),
//       child: Row(children: [
//         const Icon(Icons.circle, color: Color(0xFF4F772D), size: 10),
//         const SizedBox(width: 15),
//         Expanded(
//           child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start, children: [
//             Text(meal.mealName,
//                 style: TextStyle(
//                     fontWeight: FontWeight.bold,
//                     color: isDark ? Colors.white : Colors.black)),
//             if (meal.foodNames.isNotEmpty)
//               Text(
//                 meal.foodNames.join(' · '),
//                 style: const TextStyle(color: Colors.grey, fontSize: 12),
//                 maxLines: 1,
//                 overflow: TextOverflow.ellipsis,
//               ),
//           ]),
//         ),
//         Text('${meal.calories.toStringAsFixed(0)} kcal',
//             style: const TextStyle(
//                 color: Colors.grey, fontWeight: FontWeight.bold)),
//       ]),
//     );
//   }

//   Widget _emptyMealsCard(bool isDark) {
//     return Container(
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//           color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
//           borderRadius: BorderRadius.circular(20)),
//       child: Row(children: [
//         Icon(Icons.restaurant_menu,
//             color: isDark ? Colors.white38 : Colors.grey, size: 28),
//         const SizedBox(width: 15),
//         Expanded(
//           child: Text(
//             'Meal plan loading… Complete your profile to generate a plan.',
//             style: TextStyle(
//                 color: isDark ? Colors.white54 : Colors.grey, fontSize: 13),
//           ),
//         ),
//       ]),
//     );
//   }

//   Widget _errorBanner(String msg, bool isDark) {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
//       decoration: BoxDecoration(
//           color: Colors.orange.withValues(alpha: 0.12),
//           borderRadius: BorderRadius.circular(10),
//           border: Border.all(color: Colors.orange.withValues(alpha: 0.3))),
//       child: Row(children: [
//         const Icon(Icons.wifi_off, color: Colors.orange, size: 18),
//         const SizedBox(width: 10),
//         Expanded(
//           child: Text(msg,
//               style: const TextStyle(color: Colors.orange, fontSize: 12)),
//         ),
//       ]),
//     );
//   }

//   Widget _glassCard({required BuildContext context, required Widget child}) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;
//     return ClipRRect(
//       borderRadius: BorderRadius.circular(30),
//       child: BackdropFilter(
//         filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
//         child: Container(
//           padding: const EdgeInsets.all(25),
//           decoration: BoxDecoration(
//             color: isDark
//                 ? Colors.white.withValues(alpha: 0.05)
//                 : Colors.white.withValues(alpha: 0.4),
//             borderRadius: BorderRadius.circular(30),
//             border: Border.all(
//                 color: isDark
//                     ? Colors.white10
//                     : Colors.white.withValues(alpha: 0.5)),
//           ),
//           child: child,
//         ),
//       ),
//     );
//   }

//   Widget _blurOrb(Color color, double size) {
//     return Container(
//       width: size,
//       height: size,
//       decoration: BoxDecoration(color: color, shape: BoxShape.circle),
//     );
//   }
// }

// // ─────────────────────────────────────────────────────────────────────────────
// // DAILY FOLLOW-UP BOTTOM SHEET
// // ─────────────────────────────────────────────────────────────────────────────

// class DailyFollowUpSheet extends StatefulWidget {
//   final VoidCallback onSave;
//   const DailyFollowUpSheet({super.key, required this.onSave});

//   @override
//   State<DailyFollowUpSheet> createState() => _DailyFollowUpSheetState();
// }

// class _DailyFollowUpSheetState extends State<DailyFollowUpSheet> {
//   double _sleep = 7.0;
//   double _water = 1.5;
//   int _stressIdx = 2;
//   int _effortIdx = 2;
//   String _craving = 'None';
//   bool _saving = false;

//   final _emojis = ['😇', '😊', '😐', '😟', '😫'];

//   Future<void> _submit() async {
//     setState(() => _saving = true);
//     try {
//       final prefs = await SharedPreferences.getInstance();
//       final userId = prefs.getString('userId');

//       if (userId == null) {
//         if (mounted) {
//           _snack('No user session found. Please log in again.', error: true);
//         }
//         return;
//       }

//       final res = await http
//           .post(
//             Uri.parse('${AppConfig.baseUrl}/daily/add'),
//             headers: {'Content-Type': 'application/json'},
//             body: jsonEncode({
//               'user': userId,
//               'sleepDuration': _sleep,
//               'waterIntake': _water,
//               'stressLevel': _stressIdx + 1,
//               'physicalEffort': _effortIdx + 1,
//               'activeCravings': _craving,
//             }),
//           )
//           .timeout(const Duration(seconds: 10));

//       if (!mounted) return;

//       if (res.statusCode == 201) {
//         widget.onSave();
//         Navigator.pop(context);
//         _sendTipNotification(userId);
//         // Notify other tabs that vitals changed
//         if (context.mounted) {
//           context.read<AppState>().triggerVitalsChange();
//         }
//       } else {
//         _snack('Failed to save. Please try again.', error: true);
//       }
//     } catch (e) {
//       if (mounted) _snack('Connection error.', error: true);
//     } finally {
//       if (mounted) setState(() => _saving = false);
//     }
//   }

//   Future<void> _sendTipNotification(String userId) async {
//     debugPrint('[NOTIF] _sendTipNotification called for user: ' + userId);
//     try {
//       final prefs    = await SharedPreferences.getInstance();
//       final userName = prefs.getString('userName') ?? 'User';
//       final goal     = prefs.getString('fitnessGoal') ?? 'maintain_weight';

//       debugPrint('[NOTIF] Calling /ai/tip endpoint...');
//       final tipRes   = await http.post(
//         Uri.parse('${AppConfig.baseUrl}/ai/tip'),
//         headers: {'Content-Type': 'application/json'},
//         body: jsonEncode({
//           'userName':    userName.split(' ').first,
//           'sleep':       _sleep,
//           'water':       _water,
//           'stress':      _stressIdx + 1,
//           'effort':      _effortIdx + 1,
//           'cravings':    _craving,
//           'fitnessGoal': goal,
//           'count':       30,
//         }),
//       ).timeout(const Duration(seconds: 30));

//       debugPrint('[NOTIF] /ai/tip status: ' + tipRes.statusCode.toString());
//       debugPrint('[NOTIF] /ai/tip body: ' + tipRes.body);

//       if (tipRes.statusCode == 200) {
//         final data = jsonDecode(tipRes.body) as Map<String, dynamic>;

//         List<String> tips = [];
//         if (data['tips'] is List) {
//           tips = (data['tips'] as List)
//               .map((t) => t.toString())
//               .where((t) => t.isNotEmpty)
//               .toList();
//           debugPrint('[NOTIF] Got ' + tips.length.toString() + ' tips from list format');
//         } else {
//           final single = data['tip'] as String? ?? '';
//           if (single.isNotEmpty) {
//             // Backend returned a single tip — split it into sentences
//             // so we can drip them one per interval instead of one notification.
//             tips = single
//                 .split(RegExp(r'(?<=[.!?])\s+'))
//                 .map((s) => s.trim())
//                 .where((s) => s.length > 10)
//                 .toList();
//             if (tips.isEmpty) tips = [single];
//           }
//           debugPrint('[NOTIF] Got ' + tips.length.toString() + ' tip(s) from legacy format (split into sentences)');
//         }

//         if (tips.isNotEmpty) {
//           debugPrint('[NOTIF] Scheduling drip of ' + tips.length.toString() + ' tips...');
//           scheduleTipDrip(tips: tips, intervalMinutes: 1);
//           debugPrint('[NOTIF] Drip scheduled. First tip fired immediately.');
//         } else {
//           debugPrint('[NOTIF] No tips found in response — nothing to show.');
//         }
//       } else {
//         debugPrint('[NOTIF] Bad status from /ai/tip: ' + tipRes.statusCode.toString());
//       }
//     } catch (e) {
//       debugPrint('[NOTIF] ERROR in _sendTipNotification: ' + e.toString());
//     }
//   }

//   void _snack(String msg, {bool error = false}) {
//     ScaffoldMessenger.of(context).showSnackBar(SnackBar(
//       content: Text(msg),
//       backgroundColor: error ? Colors.redAccent : const Color(0xFF4F772D),
//     ));
//   }

//   @override
//   Widget build(BuildContext context) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;

//     return Container(
//       height: MediaQuery.of(context).size.height * 0.9,
//       padding: const EdgeInsets.all(25),
//       decoration: BoxDecoration(
//         color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
//         borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
//       ),
//       child: SingleChildScrollView(
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Center(
//               child: Container(
//                   width: 40,
//                   height: 4,
//                   color: isDark ? Colors.white24 : Colors.grey[300]),
//             ),
//             const SizedBox(height: 25),
//             Text('Daily Check-in',
//                 style: TextStyle(
//                     fontSize: 24,
//                     fontWeight: FontWeight.bold,
//                     color: isDark ? Colors.white : Colors.black)),
//             const SizedBox(height: 20),
//             _sheetHeader('Sleep Duration (Hours)',
//                 '${_sleep.toStringAsFixed(1)}h', isDark),
//             Slider(
//                 value: _sleep,
//                 min: 0,
//                 max: 12,
//                 divisions: 24,
//                 activeColor: const Color(0xFF4F772D),
//                 onChanged: (v) => setState(() => _sleep = v)),
//             _sheetHeader('Water Intake (Liters)',
//                 '${_water.toStringAsFixed(1)}L', isDark),
//             Slider(
//                 value: _water,
//                 min: 0,
//                 max: 5,
//                 divisions: 20,
//                 activeColor: Colors.blueAccent,
//                 onChanged: (v) => setState(() => _water = v)),
//             const SizedBox(height: 15),
//             Text('Stress Level',
//                 style: TextStyle(
//                     fontWeight: FontWeight.bold,
//                     fontSize: 16,
//                     color: isDark ? Colors.white : Colors.black)),
//             const SizedBox(height: 10),
//             Row(
//               mainAxisAlignment: MainAxisAlignment.spaceBetween,
//               children: List.generate(5, (i) {
//                 final sel = _stressIdx == i;
//                 return GestureDetector(
//                   onTap: () => setState(() => _stressIdx = i),
//                   child: Column(children: [
//                     Container(
//                       padding: const EdgeInsets.all(8),
//                       decoration: BoxDecoration(
//                         color: sel
//                             ? (isDark ? Colors.white24 : Colors.grey[200])
//                             : Colors.transparent,
//                         shape: BoxShape.circle,
//                       ),
//                       child: Text(_emojis[i],
//                           style: const TextStyle(fontSize: 24)),
//                     ),
//                     Text('${i + 1}',
//                         style: TextStyle(
//                             fontSize: 10,
//                             color: sel
//                                 ? (isDark ? Colors.white : const Color(0xFF4F772D))
//                                 : Colors.grey)),
//                   ]),
//                 );
//               }),
//             ),
//             const SizedBox(height: 20),
//             Text('Physical Effort',
//                 style: TextStyle(
//                     fontWeight: FontWeight.bold,
//                     fontSize: 16,
//                     color: isDark ? Colors.white : Colors.black)),
//             const SizedBox(height: 10),
//             Row(
//               mainAxisAlignment: MainAxisAlignment.spaceBetween,
//               children: List.generate(
//                   5,
//                   (i) => ChoiceChip(
//                         label: Text('${i + 1}',
//                             style: TextStyle(
//                                 color: isDark ? Colors.white : Colors.black)),
//                         selected: _effortIdx == i,
//                         selectedColor: isDark
//                             ? Colors.white.withValues(alpha: 0.2)
//                             : const Color(0xFF4F772D).withValues(alpha: 0.3),
//                         onSelected: (_) => setState(() => _effortIdx = i),
//                       )),
//             ),
//             const SizedBox(height: 20),
//             Text('Active Cravings',
//                 style: TextStyle(
//                     fontWeight: FontWeight.bold,
//                     fontSize: 16,
//                     color: isDark ? Colors.white : Colors.black)),
//             const SizedBox(height: 10),
//             Row(
//               children: ['Salt', 'Sugar', 'None']
//                   .map((opt) => Padding(
//                         padding: const EdgeInsets.only(right: 10),
//                         child: ChoiceChip(
//                           label: Text(opt,
//                               style: TextStyle(
//                                   color: isDark ? Colors.white : Colors.black)),
//                           selected: _craving == opt,
//                           selectedColor: isDark
//                               ? Colors.white.withValues(alpha: 0.2)
//                               : const Color(0xFF4F772D).withValues(alpha: 0.3),
//                           onSelected: (_) => setState(() => _craving = opt),
//                         ),
//                       ))
//                   .toList(),
//             ),
//             const SizedBox(height: 40),
//             SizedBox(
//               width: double.infinity,
//               child: ElevatedButton(
//                 style: ElevatedButton.styleFrom(
//                   backgroundColor: isDark ? Colors.white : Colors.black,
//                   padding: const EdgeInsets.symmetric(vertical: 18),
//                   shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(15)),
//                 ),
//                 onPressed: _saving ? null : _submit,
//                 child: _saving
//                     ? SizedBox(
//                         height: 20,
//                         width: 20,
//                         child: CircularProgressIndicator(
//                           strokeWidth: 2,
//                           color: isDark ? Colors.black : Colors.white,
//                         ))
//                     : Text('Save Entry',
//                         style: TextStyle(
//                             color: isDark ? Colors.black : Colors.white,
//                             fontWeight: FontWeight.bold)),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _sheetHeader(String title, String val, bool isDark) {
//     return Padding(
//       padding: const EdgeInsets.only(top: 15),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//         children: [
//           Text(title,
//               style: TextStyle(
//                   fontWeight: FontWeight.bold,
//                   fontSize: 16,
//                   color: isDark ? Colors.white : Colors.black)),
//           Text(val,
//               style: const TextStyle(
//                   color: Color(0xFF90A955), fontWeight: FontWeight.bold)),
//         ],
//       ),
//     );
//   }
// }























import 'package:flutter/material.dart';
import 'dart:ui';
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';
import 'package:provider/provider.dart';
import 'app_state.dart';
import 'user_prefs_helper.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';

// ─────────────────────────────────────────────────────────────────────────────
// DATA MODELS
// ─────────────────────────────────────────────────────────────────────────────

class _HomeData {
  final String userName;
  final double dailyCalorieTarget;
  final double proteinTarget;
  final double carbsTarget;
  final double fatTarget;
  final double bmi;
  final String bmiCategory;
  final double bodyFatPct;
  final double sleepHours;
  final double waterLiters;
  final List<_MealSlot> meals;
  final double caloriesPlanned;
  final double proteinPlanned;
  final double carbsPlanned;
  final double fatPlanned;

  const _HomeData({
    required this.userName,
    this.dailyCalorieTarget = 0,
    this.proteinTarget = 0,
    this.carbsTarget = 0,
    this.fatTarget = 0,
    this.bmi = 0,
    this.bmiCategory = '',
    this.bodyFatPct = 0,
    this.sleepHours = 0,
    this.waterLiters = 0,
    this.meals = const [],
    this.caloriesPlanned = 0,
    this.proteinPlanned = 0,
    this.carbsPlanned = 0,
    this.fatPlanned = 0,
  });
}

class _MealSlot {
  final String mealName;
  final double calories;
  final List<String> foodNames;

  const _MealSlot({
    required this.mealName,
    required this.calories,
    required this.foodNames,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// HOME TAB
// ─────────────────────────────────────────────────────────────────────────────

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

Future<void> initNotifications() async {
  const ios = DarwinInitializationSettings(
    requestAlertPermission: true,
    requestBadgePermission: true,
    requestSoundPermission: true,
    defaultPresentAlert: true,
    defaultPresentBadge: true,
    defaultPresentSound: true,
  );
  const android = AndroidInitializationSettings('@mipmap/ic_launcher');
  const init = InitializationSettings(android: android, iOS: ios);
  await flutterLocalNotificationsPlugin.initialize(init);
}

Future<void> showTipNotification(String tip, {int notifId = 0}) async {
  debugPrint('[NOTIF] showTipNotification called — id:$notifId tip:${tip.substring(0, tip.length.clamp(0, 60))}');
  final details = NotificationDetails(
    iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        presentBanner: true,
        presentList: true),
    android: AndroidNotificationDetails(
      'nutrigen_tips', 'Daily Tips',
      channelDescription: 'Personalised daily health tips from Nutrigen AI',
      importance: Importance.high, priority: Priority.high,
      fullScreenIntent: false,
      enableVibration: true,
    ),
  );
  await flutterLocalNotificationsPlugin.show(
      notifId, '💡 Nutrigen Daily Tip', tip, details);
}

Timer? _tipDripTimer;

void scheduleTipDrip({
  required List<String> tips,
  int intervalMinutes = 1,
}) {
  debugPrint('[NOTIF] scheduleTipDrip called with ${tips.length} tips, interval:$intervalMinutes s');
  _tipDripTimer?.cancel();
  _tipDripTimer = null;
  if (tips.isEmpty) return;

  showTipNotification(tips[0], notifId: 100);
  if (tips.length == 1) return;

  int index = 1;
  _tipDripTimer = Timer.periodic(Duration(seconds: intervalMinutes), (timer) {
    if (index >= tips.length) {
      timer.cancel();
      _tipDripTimer = null;
      return;
    }
    showTipNotification(tips[index], notifId: 100 + index);
    index++;
  });
}

class HomeTab extends StatefulWidget {
  final VoidCallback onProfileClick;
  final VoidCallback? onViewMealPlan;
  const HomeTab({super.key, required this.onProfileClick, this.onViewMealPlan});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  _HomeData _data = const _HomeData(userName: 'User');
  bool _isLoading = true;
  String? _errorMsg;

  int _lastReloadCount = 0;
  int _lastVitalsVersion = 0;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final appState = context.read<AppState>();
    if (appState.vitalsVersion != _lastVitalsVersion ||
        appState.reloadCount != _lastReloadCount) {
      _lastVitalsVersion = appState.vitalsVersion;
      _lastReloadCount = appState.reloadCount;
      if (!_isLoading) _loadAll();
    }
  }

  Future<void> _loadAll() async {
    setState(() { _isLoading = true; _errorMsg = null; });
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? '';
      final fullName = prefs.getString('userName') ?? 'User';
      final firstName = fullName.split(' ').first;

      final results = await Future.wait([
        _fetchUserProfile(userId),
        _fetchDailyEntry(userId),
      ]);

      final profile = results[0];
      final daily = results[1];

      final cached = prefs.getString('cachedMealPlan');
      final planDate = prefs.getString('cachedMealPlanDate') ?? '';
      final now = DateTime.now();
      final todayStr = '${now.year}-${now.month.toString().padLeft(2, "0")}-${now.day.toString().padLeft(2, "0")}';
      final planIsToday = planDate == todayStr;

      final mealPlan = (cached != null && planIsToday)
          ? (jsonDecode(cached) as Map<String, dynamic>)
          : <String, dynamic>{};
      final dailyTotals = (mealPlan['daily_totals'] as Map<String, dynamic>?) ?? {};
      final planCal = (dailyTotals['calories'] ?? 0).toDouble();
      final hasPlan = planCal > 0;

      final mealsList = ((mealPlan['meals'] as List<dynamic>?) ?? [])
          .map((m) => _MealSlot(
                mealName: m['meal_name'] as String? ?? '',
                calories: ((m['totals']?['calories']) ?? 0).toDouble(),
                foodNames: ((m['foods'] as List<dynamic>?) ?? [])
                    .map((f) => f['display_name']?.toString() ?? '')
                    .toList(),
              ))
          .toList();

      setState(() {
        _data = _HomeData(
          userName: firstName,
          dailyCalorieTarget: hasPlan ? planCal : 0,
          proteinTarget: hasPlan ? (dailyTotals['protein_g'] ?? 0).toDouble() : 0,
          carbsTarget: hasPlan ? (dailyTotals['carbohydrates_g'] ?? 0).toDouble() : 0,
          fatTarget: hasPlan ? (dailyTotals['fats_g'] ?? 0).toDouble() : 0,
          bmi: (profile['bmi'] ?? 0).toDouble(),
          bmiCategory: profile['bmiCategory'] as String? ?? '',
          bodyFatPct: (profile['bodyFatPct'] ?? 0).toDouble(),
          sleepHours: (daily['sleepDuration'] ?? 0).toDouble(),
          waterLiters: (daily['waterIntake'] ?? 0).toDouble(),
          meals: mealsList,
          caloriesPlanned: hasPlan ? planCal : 0,
          proteinPlanned: hasPlan ? (dailyTotals['protein_g'] ?? 0).toDouble() : 0,
          carbsPlanned: hasPlan ? (dailyTotals['carbohydrates_g'] ?? 0).toDouble() : 0,
          fatPlanned: hasPlan ? (dailyTotals['fats_g'] ?? 0).toDouble() : 0,
        );
        _isLoading = false;
      });

      if (hasPlan && mounted) {
        context.read<AppState>().updateIntake(
          calories: hasPlan ? (daily['caloriesEaten'] ?? 0).toDouble() : 0,
          protein: hasPlan ? (daily['proteinEaten'] ?? 0).toDouble() : 0,
          carbs: hasPlan ? (daily['carbsEaten'] ?? 0).toDouble() : 0,
          fat: hasPlan ? (daily['fatEaten'] ?? 0).toDouble() : 0,
        );
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMsg = 'Could not load data. Pull down to refresh.';
      });
    }
  }

  Future<Map<String, dynamic>> _fetchUserProfile(String userId) async {
    if (userId.isEmpty) return {};
    try {
      final res = await http.get(
        Uri.parse('${AppConfig.baseUrl}/user/$userId'),
      ).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final user = jsonDecode(res.body) as Map<String, dynamic>;
        final prefs = await SharedPreferences.getInstance();
        await saveUserToPrefs(prefs, user);
        return user;
      }
    } catch (_) {}
    return {};
  }

  Future<Map<String, dynamic>> _fetchDailyEntry(String userId) async {
    if (userId.isEmpty) return {};
    try {
      final res = await http
          .get(
            Uri.parse('${AppConfig.baseUrl}/daily/latest/$userId'),
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return {};
  }

  double _proteinPct(AppState s) {
    if (_data.proteinTarget <= 0) return 0;
    return (s.proteinEaten / _data.proteinTarget).clamp(0.0, 1.0);
  }

  double _carbsPct(AppState s) {
    if (_data.carbsTarget <= 0) return 0;
    return (s.carbsEaten / _data.carbsTarget).clamp(0.0, 1.0);
  }

  void _showDailyFollowUp() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DailyFollowUpSheet(onSave: _loadAll),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final date = DateFormat('EEEE, d MMMM').format(DateTime.now());
    final appState = context.watch<AppState>();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(
        children: [
          // Background Dynamic Lighting Elements
          Positioned(
            top: -100,
            right: -80,
            child: _blurOrb(
              const Color(0xFF4F772D).withValues(alpha: isDark ? 0.08 : 0.15),
              300,
            ),
          ),
          Positioned(
            top: 250,
            left: -120,
            child: _blurOrb(
              const Color(0xFF90A955).withValues(alpha: isDark ? 0.04 : 0.08),
              280,
            ),
          ),
          SafeArea(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF4F772D)))
                : RefreshIndicator(
                    onRefresh: _loadAll,
                    color: const Color(0xFF4F772D),
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 24),

                          // Header Bar Block
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.calendar_today_rounded, 
                                          size: 13, 
                                          color: isDark ? Colors.white60 : Colors.black45),
                                      const SizedBox(width: 6),
                                      Text(date,
                                          style: TextStyle(
                                              color: isDark ? Colors.white60 : Colors.black54, 
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                              letterSpacing: 0.3)),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text('Hello, ${_data.userName}',
                                      style: TextStyle(
                                          color: isDark ? Colors.white : const Color(0xFF1E2229),
                                          fontSize: 28,
                                          fontFamily: 'Roboto',
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: -0.5)),
                                ],
                              ),
                              GestureDetector(
                                onTap: widget.onProfileClick,
                                child: Container(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.06),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      )
                                    ],
                                  ),
                                  child: CircleAvatar(
                                    radius: 24,
                                    backgroundColor: isDark ? const Color(0xFF2A2A2A) : Colors.white,
                                    child: Icon(Icons.person_rounded,
                                        size: 26,
                                        color: isDark ? const Color(0xFF90A955) : const Color(0xFF4F772D)),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          if (_errorMsg != null) ...[
                            const SizedBox(height: 16),
                            _errorBanner(_errorMsg!, isDark),
                          ],

                          const SizedBox(height: 28),

                          // Progress Glass Dashboard
                          _glassCard(
                            context: context,
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.donut_large_rounded, 
                                        size: 18, 
                                        color: isDark ? const Color(0xFF90A955) : const Color(0xFF4F772D)),
                                    const SizedBox(width: 8),
                                    Text('Daily Progress',
                                        style: TextStyle(
                                            color: isDark ? Colors.white.withValues(alpha: 0.8) : const Color(0xFF2D3142),
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 0.5)),
                                  ],
                                ),
                                const SizedBox(height: 26),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                                  children: [
                                    _progressCircle(
                                        'Protein',
                                        _proteinPct(appState),
                                        '${appState.proteinEaten.toStringAsFixed(0)}g',
                                        const Color(0xFF3A86FF),
                                        isDark),
                                    _mainCalories(isDark, appState),
                                    _progressCircle(
                                        'Carbs',
                                        _carbsPct(appState),
                                        '${appState.carbsEaten.toStringAsFixed(0)}g',
                                        const Color(0xFFFFB703),
                                        isDark),
                                  ],
                                ),
                                if (_data.dailyCalorieTarget > 0) ...[
                                  const SizedBox(height: 22),
                                  Container(
                                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                                    decoration: BoxDecoration(
                                      color: isDark ? Colors.black12 : Colors.black.withValues(alpha: 0.03),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Text(
                                      'Eaten ${appState.caloriesEaten.toStringAsFixed(0)} / ${_data.dailyCalorieTarget.toStringAsFixed(0)} kcal · P ${appState.proteinEaten.toStringAsFixed(0)}/${_data.proteinTarget.toStringAsFixed(0)}g · C ${appState.carbsEaten.toStringAsFixed(0)}/${_data.carbsTarget.toStringAsFixed(0)}g',
                                      style: TextStyle(
                                          color: isDark ? Colors.white60 : Colors.black54, 
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          letterSpacing: 0.2),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),

                          const SizedBox(height: 32),

                          // Metric Grid Title
                          Row(
                            children: [
                              Icon(Icons.bar_chart_rounded, 
                                  color: isDark ? const Color(0xFF90A955) : const Color(0xFF4F772D), 
                                  size: 22),
                              const SizedBox(width: 8),
                              Text('Quick Stats',
                                  style: TextStyle(
                                      color: isDark ? Colors.white : const Color(0xFF2D3142),
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.2)),
                            ],
                          ),
                          const SizedBox(height: 16),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            child: Row(
                              children: [
                                _statTile(
                                    'BMI',
                                    _data.bmi > 0 ? _data.bmi.toStringAsFixed(1) : '—',
                                    Icons.monitor_weight_rounded,
                                    const Color(0xFF4F772D),
                                    isDark,
                                    subtitle: _data.bmiCategory),
                                _statTile(
                                    'Body Fat',
                                    _data.bodyFatPct > 0 ? '${_data.bodyFatPct.toStringAsFixed(1)}%' : '—',
                                    Icons.wb_sunny_rounded,
                                    const Color(0xFFE63946),
                                    isDark),
                                _statTile(
                                    'Water',
                                    '${_data.waterLiters.toStringAsFixed(1)}L',
                                    Icons.local_drink_rounded,
                                    const Color(0xFF457B9D),
                                    isDark),
                                _statTile(
                                    'Sleep',
                                    '${_data.sleepHours.toStringAsFixed(1)}h',
                                    Icons.dark_mode_rounded,
                                    const Color(0xFF7209B7),
                                    isDark),
                              ],
                            ),
                          ),

                          const SizedBox(height: 32),

                          // Interactive Logging Action Card
                          _dailyActionCard(isDark),

                          const SizedBox(height: 36),

                          // Dynamic Meal List Section
                          Row(
                            children: [
                              Icon(Icons.restaurant_menu_rounded, 
                                  color: isDark ? const Color(0xFF90A955) : const Color(0xFF4F772D), 
                                  size: 22),
                              const SizedBox(width: 8),
                              Text("Today's Meal Plan",
                                  style: TextStyle(
                                      color: isDark ? Colors.white : const Color(0xFF2D3142),
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.2)),
                            ],
                          ),
                          const SizedBox(height: 16),

                          if (_data.meals.isEmpty)
                            _emptyMealsCard(isDark)
                          else
                            ..._data.meals.map((m) => _mealSlotCard(m, isDark)),

                          const SizedBox(height: 32),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // UI HELPERS
  // ─────────────────────────────────────────────────────────────────────────────

  Widget _mainCalories(bool isDark, AppState appState) {
    final remaining = (_data.dailyCalorieTarget - appState.caloriesEaten).clamp(0, double.infinity);
    return Column(
      children: [
        Text(
          remaining > 0 ? remaining.toStringAsFixed(0) : appState.caloriesEaten.toStringAsFixed(0),
          style: TextStyle(
              color: isDark ? Colors.white : const Color(0xFF1A1C24),
              fontSize: 46,
              fontFamily: 'Roboto',
              fontWeight: FontWeight.w900,
              letterSpacing: -1),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF4F772D).withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            remaining > 0 ? 'kcal left' : 'kcal today',
            style: const TextStyle(
                color: Color(0xFF4F772D), 
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.3),
          ),
        ),
      ],
    );
  }

  Widget _progressCircle(String title, double pct, String val, Color accent, bool isDark) {
    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              height: 64,
              width: 64,
              child: CircularProgressIndicator(
                value: pct,
                strokeWidth: 6,
                color: accent,
                backgroundColor: isDark ? Colors.white.withValues(alpha: 0.07) : Colors.black.withValues(alpha: 0.04),
                strokeCap: StrokeCap.round,
              ),
            ),
            Icon(
              title == 'Protein' ? Icons.fitness_center_rounded : Icons.rice_bowl_rounded,
              size: 16,
              color: accent.withValues(alpha: 0.5),
            )
          ],
        ),
        const SizedBox(height: 12),
        Text(title, style: const TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w500)),
        const SizedBox(height: 2),
        Text(val,
            style: TextStyle(
                color: isDark ? Colors.white : const Color(0xFF2D3142),
                fontSize: 14,
                fontWeight: FontWeight.w700)),
      ],
    );
  }

  Widget _statTile(String title, String value, IconData icon, Color color, bool isDark, {String subtitle = ''}) {
    return Container(
      width: 135,
      margin: const EdgeInsets.only(right: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.03)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 16),
          Text(value,
              style: TextStyle(
                  color: isDark ? Colors.white : const Color(0xFF2D3142),
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5)),
          const SizedBox(height: 2),
          Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.w500)),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(subtitle,
                  style: TextStyle(
                      color: color, fontSize: 9, fontWeight: FontWeight.w700)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _dailyActionCard(bool isDark) {
    return GestureDetector(
      onTap: _showDailyFollowUp,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark 
                ? [const Color(0xFF1E251A), const Color(0xFF141A11)]
                : [const Color(0xFFF2F9F0), const Color(0xFFE3EFE0)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
              color: const Color(0xFF4F772D).withValues(alpha: isDark ? 0.15 : 0.2)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF4F772D).withValues(alpha: isDark ? 0.05 : 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            )
          ]
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF4F772D).withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.auto_awesome_rounded, color: Color(0xFF90A955), size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, 
                children: [
                  Text('Daily Follow-Up',
                      style: TextStyle(
                          color: isDark ? Colors.white : const Color(0xFF2D3142),
                          fontWeight: FontWeight.w800,
                          fontSize: 17)),
                  const SizedBox(height: 2),
                  Text('Log your vitals for AI analysis',
                      style: TextStyle(
                          color: isDark ? Colors.white54 : Colors.black54,
                          fontSize: 12,
                          fontWeight: FontWeight.w400)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.03),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFF4F772D), size: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _mealSlotCard(_MealSlot meal, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.03)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.1 : 0.02),
              blurRadius: 8,
              offset: const Offset(0, 2),
            )
          ]),
      child: Row(
        children: [
          Container(
            width: 5,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFF4F772D),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, 
              children: [
                Text(meal.mealName,
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: isDark ? Colors.white : const Color(0xFF1A1C24))),
                if (meal.foodNames.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    meal.foodNames.join('  ·  '),
                    style: TextStyle(color: isDark ? Colors.white38 : Colors.black45, fontSize: 12, fontWeight: FontWeight.w400),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF5F5F5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('${meal.calories.toStringAsFixed(0)} kcal',
                style: TextStyle(
                    color: isDark ? Colors.white.withValues(alpha: 0.7) : Colors.black.withValues(alpha: 0.7), 
                    fontSize: 12,
                    fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _emptyMealsCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.03))),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.restaurant_menu_rounded, color: isDark ? Colors.white38 : Colors.grey, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              'Meal plan loading… Complete your profile to generate a plan.',
              style: TextStyle(
                  color: isDark ? Colors.white60 : Colors.black54, 
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorBanner(String msg, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: Colors.orange.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.orange.withValues(alpha: 0.25))),
      child: Row(
        children: [
          const Icon(Icons.wifi_off_rounded, color: Colors.orange, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(msg,
                style: const TextStyle(color: Colors.orange, fontSize: 13, fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }

  Widget _glassCard({required BuildContext context, required Widget child}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withValues(alpha: 0.03)
                : Colors.white.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.07)
                    : Colors.white.withValues(alpha: 0.8)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                blurRadius: 16,
                offset: const Offset(0, 8),
              )
            ]
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _blurOrb(Color color, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color, 
        shape: BoxShape.circle,
      ),
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 65, sigmaY: 65),
        child: Container(color: Colors.transparent),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DAILY FOLLOW-UP BOTTOM SHEET
// ─────────────────────────────────────────────────────────────────────────────

class DailyFollowUpSheet extends StatefulWidget {
  final VoidCallback onSave;
  const DailyFollowUpSheet({super.key, required this.onSave});

  @override
  State<DailyFollowUpSheet> createState() => _DailyFollowUpSheetState();
}

class _DailyFollowUpSheetState extends State<DailyFollowUpSheet> {
  double _sleep = 7.0;
  double _water = 1.5;
  int _stressIdx = 2;
  int _effortIdx = 2;
  String _craving = 'None';
  bool _saving = false;

  final _emojis = ['😇', '😊', '😐', '😟', '😫'];

  Future<void> _submit() async {
    setState(() => _saving = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId');

      if (userId == null) {
        if (mounted) {
          _snack('No user session found. Please log in again.', error: true);
        }
        return;
      }

      final res = await http
          .post(
            Uri.parse('${AppConfig.baseUrl}/daily/add'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'user': userId,
              'sleepDuration': _sleep,
              'waterIntake': _water,
              'stressLevel': _stressIdx + 1,
              'physicalEffort': _effortIdx + 1,
              'activeCravings': _craving,
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (!mounted) return;

      if (res.statusCode == 201) {
        widget.onSave();
        Navigator.pop(context);
        _sendTipNotification(userId);
        if (context.mounted) {
          context.read<AppState>().triggerVitalsChange();
        }
      } else {
        _snack('Failed to save. Please try again.', error: true);
      }
    } catch (e) {
      if (mounted) _snack('Connection error.', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _sendTipNotification(String userId) async {
    debugPrint('[NOTIF] _sendTipNotification called for user: $userId');
    try {
      final prefs = await SharedPreferences.getInstance();
      final userName = prefs.getString('userName') ?? 'User';
      final goal = prefs.getString('fitnessGoal') ?? 'maintain_weight';

      debugPrint('[NOTIF] Calling /ai/tip endpoint...');
      final tipRes = await http.post(
        Uri.parse('${AppConfig.baseUrl}/ai/tip'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'userName': userName.split(' ').first,
          'sleep': _sleep,
          'water': _water,
          'stress': _stressIdx + 1,
          'effort': _effortIdx + 1,
          'cravings': _craving,
          'fitnessGoal': goal,
          'count': 30,
        }),
      ).timeout(const Duration(seconds: 30));

      debugPrint('[NOTIF] /ai/tip status: ${tipRes.statusCode}');
      debugPrint('[NOTIF] /ai/tip body: ${tipRes.body}');

      if (tipRes.statusCode == 200) {
        final data = jsonDecode(tipRes.body) as Map<String, dynamic>;

        List<String> tips = [];
        if (data['tips'] is List) {
          tips = (data['tips'] as List)
              .map((t) => t.toString())
              .where((t) => t.isNotEmpty)
              .toList();
          debugPrint('[NOTIF] Got ${tips.length} tips from list format');
        } else {
          final single = data['tip'] as String? ?? '';
          if (single.isNotEmpty) {
            tips = single
                .split(RegExp(r'(?<=[.!?])\s+'))
                .map((s) => s.trim())
                .where((s) => s.length > 10)
                .toList();
            if (tips.isEmpty) tips = [single];
          }
          debugPrint('[NOTIF] Got ${tips.length} tip(s) from legacy format (split into sentences)');
        }

        if (tips.isNotEmpty) {
          debugPrint('[NOTIF] Scheduling drip of ${tips.length} tips...');
          scheduleTipDrip(tips: tips, intervalMinutes: 1);
          debugPrint('[NOTIF] Drip scheduled. First tip fired immediately.');
        } else {
          debugPrint('[NOTIF] No tips found in response — nothing to show.');
        }
      } else {
        debugPrint('[NOTIF] Bad status from /ai/tip: ${tipRes.statusCode}');
      }
    } catch (e) {
      debugPrint('[NOTIF] ERROR in _sendTipNotification: $e');
    }
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? Colors.redAccent : const Color(0xFF4F772D),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF141414) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 25,
            offset: const Offset(0, -5),
          )
        ]
      ),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                  width: 48,
                  height: 5,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white24 : Colors.grey[300],
                    borderRadius: BorderRadius.circular(10),
                  )),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Icon(Icons.assignment_turned_in_rounded, 
                    color: isDark ? const Color(0xFF90A955) : const Color(0xFF4F772D)),
                const SizedBox(width: 8),
                Text('Daily Check-in',
                    style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                        color: isDark ? Colors.white : Colors.black)),
              ],
            ),
            const SizedBox(height: 24),
            
            _sheetHeader('Sleep Duration (Hours)', '${_sleep.toStringAsFixed(1)}h', isDark, Icons.king_bed_rounded),
            Slider(
                value: _sleep,
                min: 0,
                max: 12,
                divisions: 24,
                activeColor: const Color(0xFF4F772D),
                inactiveColor: isDark ? Colors.white10 : Colors.black12,
                onChanged: (v) => setState(() => _sleep = v)),
                
            _sheetHeader('Water Intake (Liters)', '${_water.toStringAsFixed(1)}L', isDark, Icons.water_drop_rounded),
            Slider(
                value: _water,
                min: 0,
                max: 5,
                divisions: 20,
                activeColor: const Color(0xFF457B9D),
                inactiveColor: isDark ? Colors.white10 : Colors.black12,
                onChanged: (v) => setState(() => _water = v)),
                
            const SizedBox(height: 24),
            Row(
              children: [
                Icon(Icons.psychology_rounded, size: 18, color: isDark ? Colors.white60 : Colors.black54),
                const SizedBox(width: 6),
                Text('Stress Level',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: isDark ? Colors.white : Colors.black)),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(5, (i) {
                final sel = _stressIdx == i;
                return GestureDetector(
                  onTap: () => setState(() => _stressIdx = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: sel
                          ? (isDark ? const Color(0xFF2A3A20) : const Color(0xFFE8F0E6))
                          : (isDark ? const Color(0xFF1F1F1F) : const Color(0xFFF7F7F7)),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: sel ? const Color(0xFF4F772D) : Colors.transparent,
                        width: 1.5,
                      )
                    ),
                    child: Column(
                      children: [
                        Text(_emojis[i], style: const TextStyle(fontSize: 24)),
                        const SizedBox(height: 4),
                        Text('${i + 1}',
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: sel
                                    ? (isDark ? Colors.white : const Color(0xFF4F772D))
                                    : Colors.grey)),
                      ],
                    ),
                  ),
                );
              }),
            ),
            
            const SizedBox(height: 26),
            Row(
              children: [
                Icon(Icons.directions_run_rounded, size: 18, color: isDark ? Colors.white60 : Colors.black54),
                const SizedBox(width: 6),
                Text('Physical Effort',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: isDark ? Colors.white : Colors.black)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(
                  5,
                  (i) => ChoiceChip(
                        label: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text('${i + 1}',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: _effortIdx == i 
                                      ? (isDark ? Colors.black : Colors.white) 
                                      : (isDark ? Colors.white : Colors.black))),
                        ),
                        selected: _effortIdx == i,
                        selectedColor: isDark ? Colors.white : const Color(0xFF4F772D),
                        backgroundColor: isDark ? const Color(0xFF1F1F1F) : const Color(0xFFF7F7F7),
                        showCheckmark: false,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        side: BorderSide.none,
                        onSelected: (_) => setState(() => _effortIdx = i),
                      )),
            ),
            
            const SizedBox(height: 26),
            Row(
              children: [
                Icon(Icons.fastfood_rounded, size: 18, color: isDark ? Colors.white60 : Colors.black54),
                const SizedBox(width: 6),
                Text('Active Cravings',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: isDark ? Colors.white : Colors.black)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: ['Salt', 'Sugar', 'None']
                  .map((opt) => Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: ChoiceChip(
                          label: Text(opt,
                              style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: _craving == opt 
                                      ? (isDark ? Colors.black : Colors.white) 
                                      : (isDark ? Colors.white : Colors.black))),
                          selected: _craving == opt,
                          selectedColor: isDark ? Colors.white : const Color(0xFF4F772D),
                          backgroundColor: isDark ? const Color(0xFF1F1F1F) : const Color(0xFFF7F7F7),
                          showCheckmark: false,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          side: BorderSide.none,
                          onSelected: (_) => setState(() => _craving = opt),
                        ),
                      ))
                  .toList(),
            ),
            
            const SizedBox(height: 42),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: isDark ? Colors.white : const Color(0xFF1A1C24),
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  elevation: 4,
                  shadowColor: Colors.black.withValues(alpha: 0.2),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                ),
                onPressed: _saving ? null : _submit,
                child: _saving
                    ? SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: isDark ? Colors.black : Colors.white,
                        ))
                    : Text('Save Entry',
                        style: TextStyle(
                            color: isDark ? Colors.black : Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5)),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _sheetHeader(String title, String val, bool isDark, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: isDark ? Colors.white60 : Colors.black54),
              const SizedBox(width: 6),
              Text(title,
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: isDark ? Colors.white : Colors.black)),
            ],
          ),
          Text(val,
              style: const TextStyle(
                  color: Color(0xFF4F772D), fontSize: 15, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}