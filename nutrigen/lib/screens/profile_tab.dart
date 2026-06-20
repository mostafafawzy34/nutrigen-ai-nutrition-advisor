// import 'package:flutter/material.dart';
// import 'package:http/http.dart' as http;
// import 'dart:convert';
// import 'package:provider/provider.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import '../providers/theme_manager.dart';
// import 'login_screen.dart';
// import '../config.dart';
// import 'user_prefs_helper.dart';
// import 'complete_profile_screen.dart';

// class ProfileTab extends StatefulWidget {
//   final VoidCallback onBackToHome;
//   final VoidCallback? onProfileEdited; // called after profile is saved
//   const ProfileTab({super.key, required this.onBackToHome, this.onProfileEdited});

//   @override
//   State<ProfileTab> createState() => _ProfileTabState();
// }

// class _ProfileTabState extends State<ProfileTab> {
//   String _displayName  = 'User';
//   String _displayEmail = 'email@example.com';
//   bool   _notificationsEnabled = true;

//   // Real values loaded from SharedPreferences
//   String _gender       = '—';
//   String _bmi          = '—';
//   String _bmiCategory  = '';
//   String _bodyFat      = '—';
//   String _goal         = '—';
//   String _dailyCal     = '—';

//   @override
//   void initState() {
//     super.initState();
//     _loadUserData();
//   }

//   Future<void> _loadUserData() async {
//     final prefs  = await SharedPreferences.getInstance();
//     final userId = prefs.getString('userId') ?? '';

//     // Always fetch fresh data from server first so profile is never stale
//     if (userId.isNotEmpty) {
//       try {
//         final res = await http.get(
//           Uri.parse('${AppConfig.baseUrl}/user/$userId'),
//         ).timeout(const Duration(seconds: 8));
//         if (res.statusCode == 200) {
//           final user = jsonDecode(res.body) as Map<String, dynamic>;
//           await saveUserToPrefs(prefs, user);
//         }
//       } catch (_) {
//         // Network error — fall through to read from cached prefs
//       }
//     }

//     const goalLabels = {
//       'lose_weight':      'Lose Weight',
//       'maintain_weight':  'Maintain Weight',
//       'gain_weight':      'Gain Weight',
//       'build_muscle':     'Build Muscle',
//     };

//     setState(() {
//       _displayName  = prefs.getString('userName')   ?? 'User';
//       _displayEmail = prefs.getString('userEmail')  ?? 'No email found';
//       _notificationsEnabled = prefs.getBool('notifications') ?? true;

//       final g = prefs.getString('gender') ?? '';
//       _gender = g.isNotEmpty
//           ? '${g[0].toUpperCase()}${g.substring(1)}'
//           : '—';

//       final bmiVal = prefs.getDouble('bmi') ?? 0;
//       _bmi         = bmiVal > 0 ? bmiVal.toStringAsFixed(1) : '—';
//       _bmiCategory = prefs.getString('bmiCategory') ?? '';

//       final bfVal = prefs.getDouble('bodyFatPct') ?? 0;
//       _bodyFat    = bfVal > 0 ? '${bfVal.toStringAsFixed(1)}%' : '—';

//       final goalKey = prefs.getString('fitnessGoal') ?? '';
//       _goal = goalLabels[goalKey] ?? (goalKey.isNotEmpty ? goalKey : '—');

//       final cal = prefs.getDouble('dailyCalories') ?? 0;
//       _dailyCal = cal > 0 ? '${cal.toStringAsFixed(0)} kcal' : '—';
//     });
//   }

//   // ── Edit Profile ────────────────────────────────────────────────────────────
//   void _openEditProfile() async {
//     final saved = await Navigator.push<bool>(
//       context,
//       MaterialPageRoute(
//         builder: (_) => const CompleteProfileScreen(isEditing: true),
//       ),
//     );
//     // Reload profile data regardless
//     _loadUserData();
//     // If the user actually saved changes, notify MainScaffold to reset MealsTab
//     if (saved == true) {
//       widget.onProfileEdited?.call();
//     }
//   }

//   // ── Notifications toggle ───────────────────────────────────────────────────
//   void _toggleNotifications(bool value) async {
//     final prefs = await SharedPreferences.getInstance();
//     await prefs.setBool('notifications', value);
//     setState(() => _notificationsEnabled = value);
//     if (mounted) {
//       ScaffoldMessenger.of(context).showSnackBar(SnackBar(
//         content: Text(value ? 'Notifications enabled' : 'Notifications silenced'),
//       ));
//     }
//   }

//   // ── Privacy Policy ─────────────────────────────────────────────────────────
//   void _showPrivacyPolicy() {
//     showDialog(
//       context: context,
//       builder: (_) => AlertDialog(
//         title: const Text('Privacy Policy'),
//         content: const SingleChildScrollView(
//           child: Text(
//             'Nutrigen AI respects your data. We only use your information '
//             'to provide personalised nutrition advice. Your data is never '
//             'sold to third parties.',
//           ),
//         ),
//         actions: [
//           TextButton(
//               onPressed: () => Navigator.pop(context),
//               child: const Text('Close')),
//         ],
//       ),
//     );
//   }

//   // ── Logout ─────────────────────────────────────────────────────────────────
//   void _handleLogout() async {
//     final isDark = Theme.of(context).brightness == Brightness.dark;
//     showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (_) => Center(
//           child: CircularProgressIndicator(
//               color: isDark ? Colors.white : Colors.black)),
//     );

//     final prefs = await SharedPreferences.getInstance();
//     await prefs.clear();

//     await Future.delayed(const Duration(seconds: 1));
//     if (!mounted) return;
//     Navigator.pushAndRemoveUntil(
//       context,
//       MaterialPageRoute(builder: (_) => const LoginScreen()),
//       (route) => false,
//     );
//   }

//   void _showLogoutConfirm() {
//     final isDark = Theme.of(context).brightness == Brightness.dark;
//     showDialog(
//       context: context,
//       builder: (_) => AlertDialog(
//         backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
//         title: Text('Log Out',
//             style: TextStyle(
//                 color: isDark ? Colors.white : Colors.black)),
//         content: Text('Are you sure you want to exit Nutrigen?',
//             style: TextStyle(
//                 color: isDark ? Colors.white70 : Colors.black54)),
//         actions: [
//           TextButton(
//               onPressed: () => Navigator.pop(context),
//               child: const Text('Cancel',
//                   style: TextStyle(color: Colors.grey))),
//           TextButton(
//               onPressed: () {
//                 Navigator.pop(context);
//                 _handleLogout();
//               },
//               child: const Text('Log Out',
//                   style: TextStyle(
//                       color: Colors.red, fontWeight: FontWeight.bold))),
//         ],
//       ),
//     );
//   }

//   // ── Build ──────────────────────────────────────────────────────────────────
//   @override
//   Widget build(BuildContext context) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;

//     return Scaffold(
//       backgroundColor: Theme.of(context).scaffoldBackgroundColor,
//       appBar: AppBar(
//         backgroundColor: Theme.of(context).scaffoldBackgroundColor,
//         elevation: 0,
//         leading: IconButton(
//           icon: Icon(Icons.arrow_back_ios_new,
//               color: isDark ? Colors.white : Colors.black, size: 20),
//           onPressed: widget.onBackToHome,
//         ),
//         title: Text('Profile',
//             style: TextStyle(
//                 fontWeight: FontWeight.bold,
//                 color: isDark ? Colors.white : Colors.black)),
//       ),
//       body: SingleChildScrollView(
//         padding: const EdgeInsets.all(20),
//         child: Column(children: [

//           // ── Avatar + name ─────────────────────────────────────────────────
//           CircleAvatar(
//             radius: 50,
//             backgroundColor:
//                 isDark ? Colors.white10 : const Color(0xFF121212),
//             child: const Icon(Icons.person, size: 50, color: Colors.white70),
//           ),
//           const SizedBox(height: 15),
//           Text(_displayName,
//               style: const TextStyle(
//                   fontSize: 22, fontWeight: FontWeight.bold)),
//           Text(_displayEmail,
//               style: const TextStyle(color: Colors.grey)),

//           const SizedBox(height: 20),

//           // ── Edit Profile button ────────────────────────────────────────────
//           SizedBox(
//             width: double.infinity,
//             height: 50,
//             child: OutlinedButton.icon(
//               onPressed: _openEditProfile,
//               icon: const Icon(Icons.edit_outlined,
//                   size: 18, color: Color(0xFF4F772D)),
//               label: const Text('Edit Profile',
//                   style: TextStyle(
//                       color: Color(0xFF4F772D),
//                       fontWeight: FontWeight.w600)),
//               style: OutlinedButton.styleFrom(
//                 side: const BorderSide(
//                     color: Color(0xFF90A955), width: 1.5),
//                 shape: RoundedRectangleBorder(
//                     borderRadius: BorderRadius.circular(14)),
//               ),
//             ),
//           ),

//           const SizedBox(height: 30),

//           // ── Health Information ─────────────────────────────────────────────
//           _sectionHeader('Health Information'),
//           _infoTile('Gender',          _gender,   Icons.person_outline,       isDark),
//           _infoTile('BMI',
//               _bmiCategory.isNotEmpty ? '$_bmi  $_bmiCategory' : _bmi,
//               Icons.speed,                                                     isDark),
//           _infoTile('Body Fat',         _bodyFat,  Icons.percent,              isDark),
//           _infoTile('Goal',             _goal,     Icons.flag_outlined,        isDark),
//           _infoTile('Daily Calories',   _dailyCal, Icons.local_fire_department_outlined, isDark),

//           const SizedBox(height: 20),

//           // ── Appearance ────────────────────────────────────────────────────
//           _sectionHeader('Appearance'),
//           _toggleTile('Dark Mode', Icons.dark_mode, isDark, (val) {
//             Provider.of<ThemeManager>(context, listen: false).toggleTheme(val);
//           }),

//           const SizedBox(height: 20),

//           // ── Account Settings ──────────────────────────────────────────────
//           _sectionHeader('Account Settings'),
//           _toggleTile('Push Notifications', Icons.notifications_none,
//               _notificationsEnabled, _toggleNotifications),
//           _tapTile('Privacy Policy', Icons.privacy_tip_outlined, isDark,
//               onTap: _showPrivacyPolicy),

//           const SizedBox(height: 40),

//           // ── Logout ────────────────────────────────────────────────────────
//           SizedBox(
//             width: double.infinity,
//             child: ElevatedButton(
//               onPressed: _showLogoutConfirm,
//               style: ElevatedButton.styleFrom(
//                 backgroundColor:
//                     Colors.red.withValues(alpha: 0.10),
//                 foregroundColor: Colors.red,
//                 elevation: 0,
//                 padding: const EdgeInsets.symmetric(vertical: 18),
//                 shape: RoundedRectangleBorder(
//                     borderRadius: BorderRadius.circular(20)),
//               ),
//               child: const Row(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   Icon(Icons.logout_rounded, size: 20),
//                   SizedBox(width: 10),
//                   Text('Log Out',
//                       style: TextStyle(
//                           fontWeight: FontWeight.bold, fontSize: 16)),
//                 ],
//               ),
//             ),
//           ),

//           const SizedBox(height: 20),
//         ]),
//       ),
//     );
//   }

//   // ── UI helpers ─────────────────────────────────────────────────────────────

//   Widget _sectionHeader(String title) => Align(
//         alignment: Alignment.centerLeft,
//         child: Padding(
//           padding: const EdgeInsets.only(bottom: 12),
//           child: Text(title,
//               style: const TextStyle(
//                   fontSize: 14,
//                   fontWeight: FontWeight.bold,
//                   color: Colors.grey)),
//         ),
//       );

//   Widget _infoTile(
//       String title, String value, IconData icon, bool isDark) {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 12),
//       decoration: BoxDecoration(
//         color: isDark
//             ? Colors.white.withValues(alpha: 0.05)
//             : const Color(0xFFF8F9FD),
//         borderRadius: BorderRadius.circular(18),
//       ),
//       child: ListTile(
//         leading: Icon(icon,
//             color: isDark ? Colors.white70 : Colors.black, size: 22),
//         title: Text(title,
//             style: const TextStyle(fontWeight: FontWeight.w600)),
//         trailing: Text(value,
//             style: const TextStyle(
//                 color: Colors.grey, fontWeight: FontWeight.bold)),
//       ),
//     );
//   }

//   Widget _tapTile(String title, IconData icon, bool isDark,
//       {VoidCallback? onTap}) {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 12),
//       decoration: BoxDecoration(
//         color: isDark
//             ? Colors.white.withValues(alpha: 0.05)
//             : const Color(0xFFF8F9FD),
//         borderRadius: BorderRadius.circular(18),
//       ),
//       child: ListTile(
//         onTap: onTap,
//         leading: Icon(icon,
//             color: isDark ? Colors.white70 : Colors.black, size: 22),
//         title: Text(title,
//             style: const TextStyle(fontWeight: FontWeight.w600)),
//         trailing: const Icon(Icons.arrow_forward_ios,
//             size: 14, color: Colors.grey),
//       ),
//     );
//   }

//   Widget _toggleTile(String title, IconData icon, bool value,
//       Function(bool) onChanged) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;
//     return Container(
//       margin: const EdgeInsets.only(bottom: 12),
//       decoration: BoxDecoration(
//         color: isDark
//             ? Colors.white.withValues(alpha: 0.05)
//             : const Color(0xFFF8F9FD),
//         borderRadius: BorderRadius.circular(18),
//       ),
//       child: SwitchListTile(
//         secondary: Icon(icon, color: const Color(0xFF90A955)),
//         title: Text(title,
//             style: const TextStyle(fontWeight: FontWeight.w600)),
//         value: value,
//         onChanged: onChanged,
//       ),
//     );
//   }
// }









import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:ui';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/theme_manager.dart';
import 'login_screen.dart';
import '../config.dart';
import 'user_prefs_helper.dart';
import 'complete_profile_screen.dart';

class ProfileTab extends StatefulWidget {
  final VoidCallback onBackToHome;
  final VoidCallback? onProfileEdited; // called after profile is saved
  const ProfileTab({super.key, required this.onBackToHome, this.onProfileEdited});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  String _displayName  = 'User';
  String _displayEmail = 'email@example.com';
  bool   _notificationsEnabled = true;

  // Real values loaded from SharedPreferences
  String _gender       = '—';
  String _bmi          = '—';
  String _bmiCategory  = '';
  String _bodyFat      = '—';
  String _goal         = '—';
  String _dailyCal     = '—';

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final prefs  = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId') ?? '';

    // Always fetch fresh data from server first so profile is never stale
    if (userId.isNotEmpty) {
      try {
        final res = await http.get(
          Uri.parse('${AppConfig.baseUrl}/user/$userId'),
        ).timeout(const Duration(seconds: 8));
        if (res.statusCode == 200) {
          final user = jsonDecode(res.body) as Map<String, dynamic>;
          await saveUserToPrefs(prefs, user);
        }
      } catch (_) {
        // Network error — fall through to read from cached prefs
      }
    }

    const goalLabels = {
      'lose_weight':      'Lose Weight',
      'maintain_weight':  'Maintain Weight',
      'gain_weight':      'Gain Weight',
      'build_muscle':     'Build Muscle',
    };

    setState(() {
      _displayName  = prefs.getString('userName')   ?? 'User';
      _displayEmail = prefs.getString('userEmail')  ?? 'No email found';
      _notificationsEnabled = prefs.getBool('notifications') ?? true;

      final g = prefs.getString('gender') ?? '';
      _gender = g.isNotEmpty
          ? '${g[0].toUpperCase()}${g.substring(1)}'
          : '—';

      final bmiVal = prefs.getDouble('bmi') ?? 0;
      _bmi         = bmiVal > 0 ? bmiVal.toStringAsFixed(1) : '—';
      _bmiCategory = prefs.getString('bmiCategory') ?? '';

      final bfVal = prefs.getDouble('bodyFatPct') ?? 0;
      _bodyFat    = bfVal > 0 ? '${bfVal.toStringAsFixed(1)}%' : '—';

      final goalKey = prefs.getString('fitnessGoal') ?? '';
      _goal = goalLabels[goalKey] ?? (goalKey.isNotEmpty ? goalKey : '—');

      final cal = prefs.getDouble('dailyCalories') ?? 0;
      _dailyCal = cal > 0 ? '${cal.toStringAsFixed(0)} kcal' : '—';
    });
  }

  // ── Edit Profile ────────────────────────────────────────────────────────────
  void _openEditProfile() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const CompleteProfileScreen(isEditing: true),
      ),
    );
    // Reload profile data regardless
    _loadUserData();
    // If the user actually saved changes, notify MainScaffold to reset MealsTab
    if (saved == true) {
      widget.onProfileEdited?.call();
    }
  }

  // ── Notifications toggle ───────────────────────────────────────────────────
  void _toggleNotifications(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notifications', value);
    setState(() => _notificationsEnabled = value);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(value ? 'Notifications enabled' : 'Notifications silenced'),
      ));
    }
  }

  // ── Privacy Policy ─────────────────────────────────────────────────────────
  void _showPrivacyPolicy() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Privacy Policy'),
        content: const SingleChildScrollView(
          child: Text(
            'Nutrigen AI respects your data. We only use your information '
            'to provide personalised nutrition advice. Your data is never '
            'sold to third parties.',
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close')),
        ],
      ),
    );
  }

  // ── Logout ─────────────────────────────────────────────────────────────────
  void _handleLogout() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Center(
          child: CircularProgressIndicator(
              color: isDark ? Colors.white : Colors.black)),
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    await Future.delayed(const Duration(seconds: 1));
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void _showLogoutConfirm() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Log Out',
            style: TextStyle(
                color: isDark ? Colors.white : Colors.black, fontWeight: FontWeight.bold)),
        content: Text('Are you sure you want to exit Nutrigen?',
            style: TextStyle(
                color: isDark ? Colors.white70 : Colors.black54)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel',
                  style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w600))),
          TextButton(
              onPressed: () {
                Navigator.pop(context);
                _handleLogout();
              },
              child: const Text('Log Out',
                  style: TextStyle(
                      color: Colors.red, fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: Container(
          margin: const EdgeInsets.only(left: 12, top: 8, bottom: 8),
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.04)),
          ),
          child: IconButton(
            icon: Icon(Icons.arrow_back_ios_new,
                color: isDark ? Colors.white70 : Colors.black87, size: 16),
            onPressed: widget.onBackToHome,
          ),
        ),
        title: Text('Profile',
            style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 22,
                letterSpacing: -0.5,
                color: isDark ? Colors.white : const Color(0xFF1E2229))),
      ),
      body: Stack(
        children: [
          // Cyber Ambient Visual Lighting Drops
          Positioned(
            top: -20,
            right: -60,
            child: _blurOrb(
              const Color(0xFF4F772D).withValues(alpha: isDark ? 0.12 : 0.14),
              260,
            ),
          ),
          Positioned(
            bottom: 40,
            left: -80,
            child: _blurOrb(
              const Color(0xFF90A955).withValues(alpha: isDark ? 0.08 : 0.10),
              280,
            ),
          ),
          SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(children: [

              // ── Avatar + Name Section ─────────────────────────────────────────
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF90A955), Color(0xFF4F772D)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF4F772D).withValues(alpha: isDark ? 0.25 : 0.15),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    )
                  ]
                ),
                child: CircleAvatar(
                  radius: 50,
                  backgroundColor: isDark ? const Color(0xFF1A1A1A) : Colors.white,
                  child: Icon(Icons.person_rounded, size: 52, color: isDark ? Colors.white70 : const Color(0xFF4F772D)),
                ),
              ),
              const SizedBox(height: 18),
              Text(_displayName,
                  style: TextStyle(
                      fontSize: 24, 
                      fontWeight: FontWeight.w900, 
                      letterSpacing: -0.5,
                      color: isDark ? Colors.white : const Color(0xFF1E2229))),
              const SizedBox(height: 4),
              Text(_displayEmail,
                  style: TextStyle(
                      color: isDark ? Colors.white38 : Colors.black45, 
                      fontWeight: FontWeight.w600,
                      fontSize: 14)),

              const SizedBox(height: 24),

              // ── Edit Profile Button ────────────────────────────────────────────
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: _openEditProfile,
                  icon: const Icon(Icons.edit_note_rounded,
                      size: 20, color: Color(0xFF4F772D)),
                  label: const Text('Edit Profile Details',
                      style: TextStyle(
                          color: Color(0xFF4F772D),
                          fontWeight: FontWeight.w700,
                          fontSize: 15)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(
                        color: Color(0xFF90A955), width: 1.5),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26)),
                    backgroundColor: const Color(0xFF4F772D).withValues(alpha: 0.02),
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // ── Health Information ─────────────────────────────────────────────
              _sectionHeader('Health Metrics'),
              _infoTile(
                'Gender', 
                _gender, 
                Icons.wc_rounded, 
                [const Color(0xFF3A86FF), const Color(0xFF00B4D8)], 
                isDark,
              ),
              _infoTile(
                'BMI Status',
                _bmiCategory.isNotEmpty ? '$_bmi  ($_bmiCategory)' : _bmi,
                Icons.speed_rounded, 
                [const Color(0xFFFFB703), const Color(0xFFFB8500)], 
                isDark,
              ),
              _infoTile(
                'Body Fat', 
                _bodyFat, 
                Icons.analytics_rounded, 
                [const Color(0xFF9B5DE5), const Color(0xFFF15BB5)], 
                isDark,
              ),
              _infoTile(
                'Fitness Goal', 
                _goal, 
                Icons.track_changes_rounded, 
                [const Color(0xFF06D6A0), const Color(0xFF007200)], 
                isDark,
              ),
              _infoTile(
                'Daily Target', 
                _dailyCal, 
                Icons.local_fire_department_rounded, 
                [const Color(0xFFFF006E), const Color(0xFFD90429)], 
                isDark,
              ),

              const SizedBox(height: 24),

              // ── Appearance ────────────────────────────────────────────────────
              _sectionHeader('Interface Styling'),
              _toggleTile(
                'Dark Theme Mode', 
                Icons.dark_mode_rounded, 
                isDark, 
                [const Color(0xFF111111), const Color(0xFF444444)],
                (val) {
                  Provider.of<ThemeManager>(context, listen: false).toggleTheme(val);
                },
              ),

              const SizedBox(height: 24),

              // ── Account Settings ──────────────────────────────────────────────
              _sectionHeader('Account System'),
              _toggleTile(
                'Push Notifications', 
                Icons.notifications_active_rounded,
                _notificationsEnabled, 
                [const Color(0xFF00C4FF), const Color(0xFF004FFF).withValues(alpha: 0.8)],
                _toggleNotifications,
              ),
              _tapTile(
                'Privacy Statement', 
                Icons.gpp_good_rounded, 
                [const Color(0xFF52B788), const Color(0xFF2D6A4F)],
                isDark,
                onTap: _showPrivacyPolicy,
              ),

              const SizedBox(height: 36),

              // ── Logout ────────────────────────────────────────────────────────
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _showLogoutConfirm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.withValues(alpha: 0.08),
                    foregroundColor: Colors.red,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(27),
                        side: BorderSide(color: Colors.red.withValues(alpha: 0.15), width: 1)),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.power_settings_new_rounded, size: 20, color: Colors.redAccent),
                      SizedBox(width: 10),
                      Text('Log Out from Account',
                          style: TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 15, letterSpacing: 0.2)),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),
            ]),
          ),
        ],
      ),
    );
  }

  // ── UI Helpers ─────────────────────────────────────────────────────────────

  Widget _sectionHeader(String title) => Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 14),
          child: Text(title.toUpperCase(),
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                  color: Colors.grey)),
        ),
      );

  Widget _infoTile(
      String title, String value, IconData icon, List<Color> gradientColors, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.04)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradientColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        title: Text(title,
            style: TextStyle(
                fontWeight: FontWeight.w700, 
                fontSize: 15,
                color: isDark ? Colors.white.withValues(alpha: 0.7) : const Color(0xFF2D3142))),
        trailing: Text(value,
            style: TextStyle(
                color: isDark ? const Color(0xFF90A955) : const Color(0xFF4F772D), 
                fontWeight: FontWeight.w900,
                fontSize: 15)),
      ),
    );
  }

  Widget _tapTile(String title, IconData icon, List<Color> gradientColors, bool isDark,
      {VoidCallback? onTap}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.04)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradientColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        title: Text(title,
            style: TextStyle(
                fontWeight: FontWeight.w700, 
                fontSize: 15,
                color: isDark ? Colors.white.withValues(alpha: 0.7) : const Color(0xFF2D3142))),
        trailing: Icon(Icons.arrow_forward_ios_rounded,
            size: 14, color: isDark ? Colors.white30 : Colors.grey),
      ),
    );
  }

  Widget _toggleTile(String title, IconData icon, bool value, List<Color> gradientColors,
      Function(bool) onChanged) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.04)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradientColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        title: Text(title,
            style: TextStyle(
                fontWeight: FontWeight.w700, 
                fontSize: 15,
                color: isDark ? Colors.white.withValues(alpha: 0.7) : const Color(0xFF2D3142))),
        trailing: Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: const Color(0xFF4F772D),
          activeTrackColor: const Color(0xFF90A955).withValues(alpha: 0.4),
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
        imageFilter: ImageFilter.blur(sigmaX: 75, sigmaY: 75),
        child: Container(color: Colors.transparent),
      ),
    );
  }
}