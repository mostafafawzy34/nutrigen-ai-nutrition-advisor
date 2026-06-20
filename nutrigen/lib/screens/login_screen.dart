

// import 'package:flutter/material.dart';
// import 'package:http/http.dart' as http;
// import 'dart:convert';
// import 'package:shared_preferences/shared_preferences.dart';
// import 'signup_screen.dart';
// import 'main_scaffold.dart';
// import 'reset_password_screen.dart';
// import '../config.dart';
// import 'user_prefs_helper.dart';

// class LoginScreen extends StatefulWidget {
//   const LoginScreen({super.key});
//   @override
//   State<LoginScreen> createState() => _LoginScreenState();
// }

// class _LoginScreenState extends State<LoginScreen>
//     with SingleTickerProviderStateMixin {
//   final TextEditingController _emailController      = TextEditingController();
//   final TextEditingController _passController       = TextEditingController();
//   final TextEditingController _resetEmailController = TextEditingController();

//   late final AnimationController _animCtrl;
//   late final Animation<double>   _fadeAnim;
//   late final Animation<Offset>   _slideAnim;

//   static const _deep   = Color(0xFF0B3D2E);
//   static const _mid    = Color(0xFF1A6B4A);
//   static const _accent = Color(0xFF00C896);
//   static const _bg     = Color(0xFFF2FAF7);
//   static const _dark   = Color(0xFF0D2B20);

//   @override
//   void initState() {
//     super.initState();
//     _animCtrl = AnimationController(
//         vsync: this, duration: const Duration(milliseconds: 900));
//     _fadeAnim  = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
//     _slideAnim = Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero)
//         .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
//     _animCtrl.forward();
//   }

//   @override
//   void dispose() {
//     _animCtrl.dispose();
//     _emailController.dispose();
//     _passController.dispose();
//     _resetEmailController.dispose();
//     super.dispose();
//   }

//   // ── Logic unchanged ────────────────────────────────────────────────────────
//   Future<void> _handleLogin() async {
//     final email    = _emailController.text.trim();
//     final password = _passController.text.trim();
//     if (email.isEmpty || password.isEmpty) {
//       _showSnackbar('Please fill in all fields', isError: true); return;
//     }
//     _showLoadingDialog();
//     try {
//       final response = await http.post(
//         Uri.parse('${AppConfig.baseUrl}/login'),
//         headers: {'Content-Type': 'application/json'},
//         body: jsonEncode({'email': email, 'password': password}),
//       ).timeout(const Duration(seconds: 15));
//       if (!mounted) return;
//       Navigator.pop(context);
//       final data = jsonDecode(response.body);
//       if (response.statusCode == 200) {
//         final prefs  = await SharedPreferences.getInstance();
//         final userId = data['user']?['_id'] ?? '';
//         await prefs.setString('userId',    userId);
//         await prefs.setString('userName',  data['user']?['fullName'] ?? 'User');
//         await prefs.setString('userEmail', data['user']?['email']    ?? '');
//         if (userId.isNotEmpty) {
//           try {
//             final pr = await http.get(
//               Uri.parse('${AppConfig.baseUrl}/user/$userId'),
//             ).timeout(const Duration(seconds: 8));
//             if (pr.statusCode == 200) {
//               await saveUserToPrefs(prefs, jsonDecode(pr.body));
//             }
//           } catch (_) {}
//           try {
//             final planRes = await http.get(
//               Uri.parse('${AppConfig.baseUrl}/meal-plan/$userId'),
//             ).timeout(const Duration(seconds: 8));
//             if (planRes.statusCode == 200) {
//               final pd = jsonDecode(planRes.body) as Map<String, dynamic>;
//               if (pd['hasPlan'] == true && pd['isToday'] == true &&
//                   pd['plan'] != null) {
//                 final now = DateTime.now();
//                 final ts  =
//                     '${now.year}-${now.month.toString().padLeft(2,"0")}-${now.day.toString().padLeft(2,"0")}';
//                 await prefs.setString('cachedMealPlan',     jsonEncode(pd['plan']));
//                 await prefs.setString('cachedMealPlanDate', ts);
//               } else {
//                 await prefs.remove('cachedMealPlan');
//                 await prefs.remove('cachedMealPlanDate');
//               }
//             }
//           } catch (_) {}
//         }
//         if (!mounted) return;
//         Navigator.pushReplacement(context,
//             MaterialPageRoute(builder: (_) => const MainScaffold()));
//       } else {
//         _showSnackbar(data['error'] ?? 'Login failed', isError: true);
//       }
//     } catch (e) {
//       if (!mounted) return;
//       Navigator.pop(context);
//       _showSnackbar('Connection error. Check your network.', isError: true);
//     }
//   }

//   Future<void> _handleForgotPassword() async {
//     final email = _resetEmailController.text.trim();
//     if (email.isEmpty) {
//       _showSnackbar('Please enter your email', isError: true); return;
//     }
//     try {
//       final response = await http.post(
//         Uri.parse('${AppConfig.baseUrl}/forgot-password'),
//         headers: {'Content-Type': 'application/json'},
//         body: jsonEncode({'email': email}),
//       ).timeout(const Duration(seconds: 10));
//       if (!mounted) return;
//       if (response.statusCode == 200) {
//         Navigator.pop(context);
//         Navigator.push(context, MaterialPageRoute(
//             builder: (_) => ResetPasswordScreen(email: email)));
//         _resetEmailController.clear();
//       } else {
//         final d = jsonDecode(response.body);
//         _showSnackbar(d['error'] ?? 'User not found', isError: true);
//       }
//     } catch (e) {
//       if (mounted) _showSnackbar('Connection error.', isError: true);
//     }
//   }

//   void _showSnackbar(String message, {required bool isError}) {
//     ScaffoldMessenger.of(context).showSnackBar(SnackBar(
//       content: Text(message),
//       backgroundColor: isError ? Colors.redAccent : Colors.green,
//       behavior: SnackBarBehavior.floating,
//     ));
//   }

//   void _showLoadingDialog() {
//     showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (_) => Center(child: Container(
//         padding: const EdgeInsets.all(20),
//         decoration: BoxDecoration(
//             color: Colors.white, borderRadius: BorderRadius.circular(15)),
//         child: Column(mainAxisSize: MainAxisSize.min, children: [
//           const CircularProgressIndicator(color: _mid),
//           const SizedBox(height: 15),
//           const Text('Logging in…',
//               style: TextStyle(
//                   decoration: TextDecoration.none,
//                   color: _dark,
//                   fontSize: 16)),
//         ]),
//       )),
//     );
//   }

//   void _showResetPasswordDialog() {
//     showDialog(
//       context: context,
//       builder: (_) => AlertDialog(
//         backgroundColor: Colors.white,
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
//         title: const Text('Reset Password',
//             style: TextStyle(color: _dark)),
//         content: Column(mainAxisSize: MainAxisSize.min, children: [
//           const Text('Enter the email linked to your account.',
//               style: TextStyle(color: Colors.grey)),
//           const SizedBox(height: 20),
//           TextField(
//             controller: _resetEmailController,
//             decoration: InputDecoration(
//               prefixIcon: const Icon(Icons.email_outlined),
//               hintText: 'Email Address',
//               border: OutlineInputBorder(
//                   borderRadius: BorderRadius.circular(12)),
//             ),
//           ),
//         ]),
//         actions: [
//           TextButton(
//               onPressed: () => Navigator.pop(context),
//               child: const Text('Cancel')),
//           ElevatedButton(
//             style: ElevatedButton.styleFrom(
//               backgroundColor: _mid,
//               shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(10)),
//             ),
//             onPressed: _handleForgotPassword,
//             child: const Text('Reset Password',
//                 style: TextStyle(color: Colors.white)),
//           ),
//         ],
//       ),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;

//     return Scaffold(
//       backgroundColor: isDark ? const Color(0xFF0A1A12) : _bg,
//       body: Stack(children: [

//         // ── Top teal panel ──────────────────────────────────────────────
//         Positioned(
//           top: 0, left: 0, right: 0,
//           height: MediaQuery.of(context).size.height * 0.50,
//           child: Container(
//             decoration: BoxDecoration(
//               gradient: LinearGradient(
//                 begin: Alignment.topLeft,
//                 end: Alignment.bottomRight,
//                 colors: isDark
//                     ? [const Color(0xFF061A10), const Color(0xFF0B3D2E)]
//                     : [const Color(0xFF0B3D2E), const Color(0xFF1A6B4A)],
//               ),
//               borderRadius: const BorderRadius.only(
//                 bottomLeft:  Radius.circular(52),
//                 bottomRight: Radius.circular(52),
//               ),
//             ),
//           ),
//         ),

//         // ── Dot pattern ──────────────────────────────────────────────────
//         Positioned(
//           top: 0, left: 0, right: 0,
//           height: MediaQuery.of(context).size.height * 0.50,
//           child: ClipRRect(
//             borderRadius: const BorderRadius.only(
//               bottomLeft:  Radius.circular(52),
//               bottomRight: Radius.circular(52),
//             ),
//             child: CustomPaint(painter: _DotsPainter()),
//           ),
//         ),

//         // ── Accent circles ────────────────────────────────────────────────
//         Positioned(
//           top: -50, right: -50,
//           child: Container(
//             width: 160, height: 160,
//             decoration: BoxDecoration(
//               shape: BoxShape.circle,
//               color: _accent.withValues(alpha: 0.10),
//             ),
//           ),
//         ),
//         Positioned(
//           top: 60, left: -30,
//           child: Container(
//             width: 90, height: 90,
//             decoration: BoxDecoration(
//               shape: BoxShape.circle,
//               color: _accent.withValues(alpha: 0.06),
//             ),
//           ),
//         ),

//         // ── Main content ──────────────────────────────────────────────────
//         SingleChildScrollView(
//           child: Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 30),
//             child: SlideTransition(
//               position: _slideAnim,
//               child: FadeTransition(
//                 opacity: _fadeAnim,
//                 child: Column(children: [

//                   // Logo block — exactly as tall as the panel (42%)
//                   // so fields always start below the green area
//                   SizedBox(
//                     height: MediaQuery.of(context).size.height * 0.50,
//                     child: Column(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         const Icon(Icons.eco_rounded,
//                             size: 100, color: Colors.white),
//                         const SizedBox(height: 8),
//                         const Text('Welcome Back',
//                             style: TextStyle(
//                                 fontSize: 36,
//                                 fontWeight: FontWeight.bold,
//                                 color: Colors.white)),
//                         const SizedBox(height: 4),
//                         Text('Login to your Nutrigen account',
//                             style: TextStyle(
//                                 color: _accent.withValues(alpha: 0.9))),
//                       ],
//                     ),
//                   ),

//                   // Fields — on the light background below the panel
//                   const SizedBox(height: 30),
//                   _buildTextField('Email Address', Icons.email_outlined,
//                       controller: _emailController),
//                   const SizedBox(height: 20),
//                   _buildTextField('Password', Icons.lock_outline,
//                       controller: _passController, isPass: true),

//                   Align(
//                     alignment: Alignment.centerRight,
//                     child: TextButton(
//                       onPressed: _showResetPasswordDialog,
//                       child: Text('Forgot Password?',
//                           style: TextStyle(color: _mid)),
//                     ),
//                   ),
//                   const SizedBox(height: 10),

//                   SizedBox(
//                     width: double.infinity, height: 55,
//                     child: ElevatedButton(
//                       onPressed: _handleLogin,
//                       style: ElevatedButton.styleFrom(
//                         backgroundColor: isDark ? _accent : _deep,
//                         foregroundColor: isDark ? _dark : Colors.white,
//                         shape: RoundedRectangleBorder(
//                             borderRadius: BorderRadius.circular(10)),
//                       ),
//                       child: const Text('Login',
//                           style: TextStyle(
//                               color: Colors.white,
//                               fontSize: 18,
//                               fontWeight: FontWeight.bold)),
//                     ),
//                   ),
//                   const SizedBox(height: 20),

//                   Row(mainAxisAlignment: MainAxisAlignment.center, children: [
//                     Text("Don't have an account? ",
//                         style: TextStyle(
//                             color: isDark ? Colors.white54 : Colors.black87)),
//                     GestureDetector(
//                       onTap: () => Navigator.push(context,
//                           MaterialPageRoute(
//                               builder: (_) => const SignUpScreen())),
//                       child: Text('Sign Up',
//                           style: TextStyle(
//                               color: isDark ? _accent : _mid,
//                               fontWeight: FontWeight.bold)),
//                     ),
//                   ]),
//                   const SizedBox(height: 40),
//                 ]),
//               ),
//             ),
//           ),
//         ),
//       ]),
//     );
//   }

//   // Original field widget — unchanged
//   Widget _buildTextField(String label, IconData icon,
//       {required TextEditingController controller, bool isPass = false}) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;
//     return TextField(
//       controller: controller,
//       obscureText: isPass,
//       style: TextStyle(color: isDark ? Colors.white : _dark),
//       decoration: InputDecoration(
//         prefixIcon: Icon(icon, color: isDark ? const Color(0xFF00C896) : _mid),
//         labelText: label,
//         labelStyle: TextStyle(color: isDark ? Colors.white54 : Colors.grey),
//         filled: isDark,
//         fillColor: isDark ? Colors.white.withValues(alpha: 0.05) : null,
//         border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
//         enabledBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(10),
//           borderSide: BorderSide(
//               color: isDark ? Colors.white24 : Colors.grey),
//         ),
//         focusedBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(10),
//           borderSide: BorderSide(
//               color: isDark ? const Color(0xFF00C896) : _mid, width: 2),
//         ),
//       ),
//     );
//   }
// }

// class _DotsPainter extends CustomPainter {
//   @override
//   void paint(Canvas canvas, Size size) {
//     final paint = Paint()
//       ..color = Colors.white.withValues(alpha: 0.07)
//       ..style = PaintingStyle.fill;
//     const spacing = 26.0;
//     for (double x = 0; x < size.width + spacing; x += spacing) {
//       for (double y = 0; y < size.height + spacing; y += spacing) {
//         canvas.drawCircle(Offset(x, y), 2.2, paint);
//       }
//     }
//   }

//   @override
//   bool shouldRepaint(_) => false;
// }












// import 'package:flutter/material.dart';
// import 'package:http/http.dart' as http;
// import 'dart:convert';
// import 'package:shared_preferences/shared_preferences.dart';
// import 'signup_screen.dart';
// import 'main_scaffold.dart';
// import 'reset_password_screen.dart';
// import '../config.dart';
// import 'user_prefs_helper.dart';

// class LoginScreen extends StatefulWidget {
//   const LoginScreen({super.key});
//   @override
//   State<LoginScreen> createState() => _LoginScreenState();
// }

// class _LoginScreenState extends State<LoginScreen>
//     with SingleTickerProviderStateMixin {
//   final TextEditingController _emailController      = TextEditingController();
//   final TextEditingController _passController       = TextEditingController();
//   final TextEditingController _resetEmailController = TextEditingController();

//   late final AnimationController _animCtrl;
//   late final Animation<double>   _fadeAnim;
//   late final Animation<Offset>   _slideAnim;

//   static const _mid    = Color(0xFF2D6A4F);
//   static const _accent = Color(0xFF52B788);
//   static const _dark   = Color(0xFF1B4332);

//   @override
//   void initState() {
//     super.initState();
//     _animCtrl = AnimationController(
//         vsync: this, duration: const Duration(milliseconds: 900));
//     _fadeAnim  = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
//     _slideAnim = Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero)
//         .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
//     _animCtrl.forward();
//   }

//   @override
//   void dispose() {
//     _animCtrl.dispose();
//     _emailController.dispose();
//     _passController.dispose();
//     _resetEmailController.dispose();
//     super.dispose();
//   }

//   Future<void> _handleLogin() async {
//     final email    = _emailController.text.trim();
//     final password = _passController.text.trim();
//     if (email.isEmpty || password.isEmpty) {
//       _showSnackbar('Please fill in all fields', isError: true); return;
//     }
//     _showLoadingDialog();
//     try {
//       final response = await http.post(
//         Uri.parse('${AppConfig.baseUrl}/login'),
//         headers: {'Content-Type': 'application/json'},
//         body: jsonEncode({'email': email, 'password': password}),
//       ).timeout(const Duration(seconds: 15));
//       if (!mounted) return;
//       Navigator.pop(context);
//       final data = jsonDecode(response.body);
//       if (response.statusCode == 200) {
//         final prefs  = await SharedPreferences.getInstance();
//         final userId = data['user']?['_id'] ?? '';
//         await prefs.setString('userId',    userId);
//         await prefs.setString('userName',  data['user']?['fullName'] ?? 'User');
//         await prefs.setString('userEmail', data['user']?['email']    ?? '');
//         if (userId.isNotEmpty) {
//           try {
//             final pr = await http.get(
//               Uri.parse('${AppConfig.baseUrl}/user/$userId'),
//             ).timeout(const Duration(seconds: 8));
//             if (pr.statusCode == 200) {
//               await saveUserToPrefs(prefs, jsonDecode(pr.body));
//             }
//           } catch (_) {}
//           try {
//             final planRes = await http.get(
//               Uri.parse('${AppConfig.baseUrl}/meal-plan/$userId'),
//             ).timeout(const Duration(seconds: 8));
//             if (planRes.statusCode == 200) {
//               final pd = jsonDecode(planRes.body) as Map<String, dynamic>;
//               if (pd['hasPlan'] == true && pd['isToday'] == true &&
//                   pd['plan'] != null) {
//                 final now = DateTime.now();
//                 final ts  =
//                     '${now.year}-${now.month.toString().padLeft(2,"0")}-${now.day.toString().padLeft(2,"0")}';
//                 await prefs.setString('cachedMealPlan',     jsonEncode(pd['plan']));
//                 await prefs.setString('cachedMealPlanDate', ts);
//               } else {
//                 await prefs.remove('cachedMealPlan');
//                 await prefs.remove('cachedMealPlanDate');
//               }
//             }
//           } catch (_) {}
//         }
//         if (!mounted) return;
//         Navigator.pushReplacement(context,
//             MaterialPageRoute(builder: (_) => const MainScaffold()));
//       } else {
//         _showSnackbar(data['error'] ?? 'Login failed', isError: true);
//       }
//     } catch (e) {
//       if (!mounted) return;
//       Navigator.pop(context);
//       _showSnackbar('Connection error. Check your network.', isError: true);
//     }
//   }

//   Future<void> _handleForgotPassword() async {
//     final email = _resetEmailController.text.trim();
//     if (email.isEmpty) {
//       _showSnackbar('Please enter your email', isError: true); return;
//     }
//     try {
//       final response = await http.post(
//         Uri.parse('${AppConfig.baseUrl}/forgot-password'),
//         headers: {'Content-Type': 'application/json'},
//         body: jsonEncode({'email': email}),
//       ).timeout(const Duration(seconds: 10));
//       if (!mounted) return;
//       if (response.statusCode == 200) {
//         Navigator.pop(context);
//         Navigator.push(context, MaterialPageRoute(
//             builder: (_) => ResetPasswordScreen(email: email)));
//         _resetEmailController.clear();
//       } else {
//         final d = jsonDecode(response.body);
//         _showSnackbar(d['error'] ?? 'User not found', isError: true);
//       }
//     } catch (e) {
//       if (mounted) _showSnackbar('Connection error.', isError: true);
//     }
//   }

//   // FIX: was Colors.green — now uses _mid to match app palette
//   void _showSnackbar(String message, {required bool isError}) {
//     ScaffoldMessenger.of(context).showSnackBar(SnackBar(
//       content: Text(message),
//       backgroundColor: isError ? Colors.redAccent : _mid,
//       behavior: SnackBarBehavior.floating,
//     ));
//   }

//   // FIX: loading dialog now uses isDark
//   void _showLoadingDialog() {
//     final isDark = Theme.of(context).brightness == Brightness.dark;
//     showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (_) => Center(child: Container(
//         padding: const EdgeInsets.all(20),
//         decoration: BoxDecoration(
//             color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
//             borderRadius: BorderRadius.circular(15)),
//         child: Column(mainAxisSize: MainAxisSize.min, children: [
//           CircularProgressIndicator(color: isDark ? _accent : _mid),
//           const SizedBox(height: 15),
//           Text('Logging in…',
//               style: TextStyle(
//                   decoration: TextDecoration.none,
//                   color: isDark ? Colors.white : _dark,
//                   fontSize: 16)),
//         ]),
//       )),
//     );
//   }

//   // FIX: reset dialog now uses isDark
//   void _showResetPasswordDialog() {
//     final isDark = Theme.of(context).brightness == Brightness.dark;
//     showDialog(
//       context: context,
//       builder: (_) => AlertDialog(
//         backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
//         title: Text('Reset Password',
//             style: TextStyle(color: isDark ? Colors.white : _dark)),
//         content: Column(mainAxisSize: MainAxisSize.min, children: [
//           Text('Enter the email linked to your account.',
//               style: TextStyle(
//                   color: isDark ? Colors.white54 : Colors.grey)),
//           const SizedBox(height: 20),
//           TextField(
//             controller: _resetEmailController,
//             style: TextStyle(color: isDark ? Colors.white : Colors.black),
//             decoration: InputDecoration(
//               prefixIcon: Icon(Icons.email_outlined,
//                   color: isDark ? _accent : _mid),
//               hintText: 'Email Address',
//               hintStyle: TextStyle(
//                   color: isDark ? Colors.white30 : Colors.grey),
//               enabledBorder: OutlineInputBorder(
//                   borderRadius: BorderRadius.circular(12),
//                   borderSide: BorderSide(
//                       color: isDark ? Colors.white24 : Colors.grey)),
//               focusedBorder: OutlineInputBorder(
//                   borderRadius: BorderRadius.circular(12),
//                   borderSide: BorderSide(
//                       color: isDark ? _accent : _mid, width: 2)),
//             ),
//           ),
//         ]),
//         actions: [
//           TextButton(
//               onPressed: () => Navigator.pop(context),
//               child: Text('Cancel',
//                   style: TextStyle(
//                       color: isDark ? Colors.white54 : Colors.grey))),
//           ElevatedButton(
//             style: ElevatedButton.styleFrom(
//               backgroundColor: isDark ? _accent : _mid,
//               foregroundColor: isDark ? _dark : Colors.white,
//               shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(10)),
//             ),
//             onPressed: _handleForgotPassword,
//             child: const Text('Reset Password'),
//           ),
//         ],
//       ),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;

//     return Scaffold(
//       backgroundColor: Theme.of(context).scaffoldBackgroundColor,
//       body: Stack(children: [

//         Positioned(
//           top: 0, left: 0, right: 0,
//           height: MediaQuery.of(context).size.height * 0.42,
//           child: Container(
//             decoration: BoxDecoration(
//               gradient: LinearGradient(
//                 begin: Alignment.topLeft,
//                 end: Alignment.bottomRight,
//                 colors: isDark
//                     ? [const Color(0xFF1A1A1A), Colors.black]
//                     : [const Color.fromARGB(255, 21, 81, 56), _mid],
//               ),
//               borderRadius: const BorderRadius.only(
//                 bottomLeft:  Radius.circular(52),
//                 bottomRight: Radius.circular(52),
//               ),
//             ),
//           ),
//         ),

//         Positioned(
//           top: 0, left: 0, right: 0,
//           height: MediaQuery.of(context).size.height * 0.50,
//           child: ClipRRect(
//             borderRadius: const BorderRadius.only(
//               bottomLeft:  Radius.circular(52),
//               bottomRight: Radius.circular(52),
//             ),
//             child: CustomPaint(painter: _DotsPainter()),
//           ),
//         ),

//         Positioned(
//           top: -50, right: -50,
//           child: Container(
//             width: 160, height: 160,
//             decoration: BoxDecoration(
//               shape: BoxShape.circle,
//               color: const Color(0xFF52B788).withValues(alpha: 0.10),
//             ),
//           ),
//         ),
//         Positioned(
//           top: 60, left: -30,
//           child: Container(
//             width: 90, height: 90,
//             decoration: BoxDecoration(
//               shape: BoxShape.circle,
//               color: const Color(0xFF52B788).withValues(alpha: 0.06),
//             ),
//           ),
//         ),

//         SingleChildScrollView(
//           child: Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 30),
//             child: SlideTransition(
//               position: _slideAnim,
//               child: FadeTransition(
//                 opacity: _fadeAnim,
//                 child: Column(children: [

//                   SizedBox(
//                     height: MediaQuery.of(context).size.height * 0.50,
//                     child: Column(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         const Icon(Icons.eco_rounded,
//                             size: 100, color: Colors.white),
//                         const SizedBox(height: 8),
//                         const Text('Welcome Back',
//                             style: TextStyle(
//                                 fontSize: 36,
//                                 fontWeight: FontWeight.bold,
//                                 color: Colors.white)),
//                         const SizedBox(height: 4),
//                         Text('Login to your Nutrigen account',
//                             style: TextStyle(
//                                 color: const Color(0xFF52B788).withValues(alpha: 0.9))),
//                       ],
//                     ),
//                   ),

//                   const SizedBox(height: 1),
//                   _buildTextField('Email Address', Icons.email_outlined,
//                       controller: _emailController),
//                   const SizedBox(height: 20),
//                   _buildTextField('Password', Icons.lock_outline,
//                       controller: _passController, isPass: true),

//                   Align(
//                     alignment: Alignment.centerRight,
//                     child: TextButton(
//                       onPressed: _showResetPasswordDialog,
//                       child: Text('Forgot Password?',
//                           style: TextStyle(
//                               color: isDark ? _accent : _mid)),
//                     ),
//                   ),
//                   const SizedBox(height: 10),

//                   SizedBox(
//                     width: double.infinity, height: 55,
//                     child: ElevatedButton(
//                       onPressed: _handleLogin,
//                       style: ElevatedButton.styleFrom(
//                         backgroundColor: isDark ? _accent :const Color.fromARGB(255, 21, 81, 56),
//                         foregroundColor: isDark ? _dark : Colors.white,
//                         shape: RoundedRectangleBorder(
//                             borderRadius: BorderRadius.circular(10)),
//                       ),
//                       // FIX: removed hardcoded Colors.white — use foregroundColor
//                       child: const Text('Login',
//                           style: TextStyle(
//                               fontSize: 18,
//                               fontWeight: FontWeight.bold)),
//                     ),
//                   ),
//                   const SizedBox(height: 20),

//                   Row(mainAxisAlignment: MainAxisAlignment.center, children: [
//                     Text("Don't have an account? ",
//                         style: TextStyle(
//                             color: isDark ? Colors.white54 : Colors.black87)),
//                     GestureDetector(
//                       onTap: () => Navigator.push(context,
//                           MaterialPageRoute(
//                               builder: (_) => const SignUpScreen())),
//                       child: Text('Sign Up',
//                           style: TextStyle(
//                               color: isDark ? _accent : _mid,
//                               fontWeight: FontWeight.bold)),
//                     ),
//                   ]),
//                   const SizedBox(height: 40),
//                 ]),
//               ),
//             ),
//           ),
//         ),
//       ]),
//     );
//   }

//   Widget _buildTextField(String label, IconData icon,
//       {required TextEditingController controller, bool isPass = false}) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;
//     return TextField(
//       controller: controller,
//       obscureText: isPass,
//       style: TextStyle(color: isDark ? Colors.white : Colors.black),
//       decoration: InputDecoration(
//         prefixIcon: Icon(icon, color: isDark ? _accent : _mid),
//         labelText: label,
//         labelStyle: TextStyle(color: isDark ? Colors.white54 : Colors.grey),
//         filled: isDark,
//         fillColor: isDark ? Colors.white.withValues(alpha: 0.05) : null,
//         border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
//         enabledBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(10),
//           borderSide: BorderSide(
//               color: isDark ? Colors.white24 : Colors.grey),
//         ),
//         focusedBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(10),
//           borderSide: BorderSide(
//               color: isDark ? _accent : _mid, width: 2),
//         ),
//       ),
//     );
//   }
// }

// class _DotsPainter extends CustomPainter {
//   @override
//   void paint(Canvas canvas, Size size) {
//     final paint = Paint()
//       ..color = Colors.white.withValues(alpha: 0.07)
//       ..style = PaintingStyle.fill;
//     const spacing = 26.0;
//     for (double x = 0; x < size.width + spacing; x += spacing) {
//       for (double y = 0; y < size.height + spacing; y += spacing) {
//         canvas.drawCircle(Offset(x, y), 2.2, paint);
//       }
//     }
//   }
//   @override
//   bool shouldRepaint(_) => false;
// }











import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'signup_screen.dart';
import 'main_scaffold.dart';
import 'reset_password_screen.dart';
import '../config.dart';
import 'user_prefs_helper.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _emailController      = TextEditingController();
  final TextEditingController _passController       = TextEditingController();
  final TextEditingController _resetEmailController = TextEditingController();

  // ── eye toggle ──────────────────────────────────────────────────────────────
  bool _obscurePass = true;

  late final AnimationController _animCtrl;
  late final Animation<double>   _fadeAnim;
  late final Animation<Offset>   _slideAnim;

  static const _mid    = Color(0xFF2D6A4F);
  static const _accent = Color(0xFF52B788);
  static const _dark   = Color(0xFF1B4332);

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));
    _fadeAnim  = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _emailController.dispose();
    _passController.dispose();
    _resetEmailController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final email    = _emailController.text.trim();
    final password = _passController.text.trim();
    if (email.isEmpty || password.isEmpty) {
      _showSnackbar('Please fill in all fields', isError: true); return;
    }
    _showLoadingDialog();
    try {
      final response = await http.post(
        Uri.parse('${AppConfig.baseUrl}/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      ).timeout(const Duration(seconds: 15));
      if (!mounted) return;
      Navigator.pop(context);
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        final prefs  = await SharedPreferences.getInstance();
        final userId = data['user']?['_id'] ?? '';
        await prefs.setString('userId',    userId);
        await prefs.setString('userName',  data['user']?['fullName'] ?? 'User');
        await prefs.setString('userEmail', data['user']?['email']    ?? '');
        if (userId.isNotEmpty) {
          try {
            final pr = await http.get(
              Uri.parse('${AppConfig.baseUrl}/user/$userId'),
            ).timeout(const Duration(seconds: 8));
            if (pr.statusCode == 200) {
              await saveUserToPrefs(prefs, jsonDecode(pr.body));
            }
          } catch (_) {}
          try {
            final planRes = await http.get(
              Uri.parse('${AppConfig.baseUrl}/meal-plan/$userId'),
            ).timeout(const Duration(seconds: 8));
            if (planRes.statusCode == 200) {
              final pd = jsonDecode(planRes.body) as Map<String, dynamic>;
              if (pd['hasPlan'] == true && pd['isToday'] == true &&
                  pd['plan'] != null) {
                final now = DateTime.now();
                final ts  =
                    '${now.year}-${now.month.toString().padLeft(2,"0")}-${now.day.toString().padLeft(2,"0")}';
                await prefs.setString('cachedMealPlan',     jsonEncode(pd['plan']));
                await prefs.setString('cachedMealPlanDate', ts);
              } else {
                await prefs.remove('cachedMealPlan');
                await prefs.remove('cachedMealPlanDate');
              }
            }
          } catch (_) {}
        }
        if (!mounted) return;
        Navigator.pushReplacement(context,
            MaterialPageRoute(builder: (_) => const MainScaffold()));
      } else {
        _showSnackbar(data['error'] ?? 'Login failed', isError: true);
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      _showSnackbar('Connection error. Check your network.', isError: true);
    }
  }

  Future<void> _handleForgotPassword() async {
    final email = _resetEmailController.text.trim();
    if (email.isEmpty) {
      _showSnackbar('Please enter your email', isError: true); return;
    }
    try {
      final response = await http.post(
        Uri.parse('${AppConfig.baseUrl}/forgot-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email}),
      ).timeout(const Duration(seconds: 10));
      if (!mounted) return;
      if (response.statusCode == 200) {
        Navigator.pop(context);
        Navigator.push(context, MaterialPageRoute(
            builder: (_) => ResetPasswordScreen(email: email)));
        _resetEmailController.clear();
      } else {
        final d = jsonDecode(response.body);
        _showSnackbar(d['error'] ?? 'User not found', isError: true);
      }
    } catch (e) {
      if (mounted) _showSnackbar('Connection error.', isError: true);
    }
  }

  // FIX: was Colors.green — now uses _mid to match app palette
  void _showSnackbar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: isError ? Colors.redAccent : _mid,
      behavior: SnackBarBehavior.floating,
    ));
  }

  // FIX: loading dialog now uses isDark
  void _showLoadingDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Center(child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: BorderRadius.circular(15)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          CircularProgressIndicator(color: isDark ? _accent : _mid),
          const SizedBox(height: 15),
          Text('Logging in…',
              style: TextStyle(
                  decoration: TextDecoration.none,
                  color: isDark ? Colors.white : _dark,
                  fontSize: 16)),
        ]),
      )),
    );
  }

  // FIX: reset dialog now uses isDark
  void _showResetPasswordDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Reset Password',
            style: TextStyle(color: isDark ? Colors.white : _dark)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Enter the email linked to your account.',
              style: TextStyle(
                  color: isDark ? Colors.white54 : Colors.grey)),
          const SizedBox(height: 20),
          TextField(
            controller: _resetEmailController,
            style: TextStyle(color: isDark ? Colors.white : Colors.black),
            decoration: InputDecoration(
              prefixIcon: Icon(Icons.email_outlined,
                  color: isDark ? _accent : _mid),
              hintText: 'Email Address',
              hintStyle: TextStyle(
                  color: isDark ? Colors.white30 : Colors.grey),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                      color: isDark ? Colors.white24 : Colors.grey)),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                      color: isDark ? _accent : _mid, width: 2)),
            ),
          ),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel',
                  style: TextStyle(
                      color: isDark ? Colors.white54 : Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: isDark ? _accent : _mid,
              foregroundColor: isDark ? _dark : Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: _handleForgotPassword,
            child: const Text('Reset Password'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(children: [

        Positioned(
          top: 0, left: 0, right: 0,
          height: MediaQuery.of(context).size.height * 0.42,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? [const Color(0xFF1A1A1A), Colors.black]
                    : [const Color.fromARGB(255, 21, 81, 56), _mid],
              ),
              borderRadius: const BorderRadius.only(
                bottomLeft:  Radius.circular(52),
                bottomRight: Radius.circular(52),
              ),
            ),
          ),
        ),

        Positioned(
          top: 0, left: 0, right: 0,
          height: MediaQuery.of(context).size.height * 0.50,
          child: ClipRRect(
            borderRadius: const BorderRadius.only(
              bottomLeft:  Radius.circular(52),
              bottomRight: Radius.circular(52),
            ),
            child: CustomPaint(painter: _DotsPainter()),
          ),
        ),

        Positioned(
          top: -50, right: -50,
          child: Container(
            width: 160, height: 160,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF52B788).withValues(alpha: 0.10),
            ),
          ),
        ),
        Positioned(
          top: 60, left: -30,
          child: Container(
            width: 90, height: 90,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF52B788).withValues(alpha: 0.06),
            ),
          ),
        ),

        SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 30),
            child: SlideTransition(
              position: _slideAnim,
              child: FadeTransition(
                opacity: _fadeAnim,
                child: Column(children: [

                  SizedBox(
                    height: MediaQuery.of(context).size.height * 0.50,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.eco_rounded,
                            size: 100, color: Colors.white),
                        const SizedBox(height: 8),
                        const Text('Welcome Back',
                            style: TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.bold,
                                color: Colors.white)),
                        const SizedBox(height: 4),
                        Text('Login to your Nutrigen account',
                            style: TextStyle(
                                color: const Color(0xFF52B788).withValues(alpha: 0.9))),
                      ],
                    ),
                  ),

                  const SizedBox(height: 1),
                  _buildTextField('Email Address', Icons.email_outlined,
                      controller: _emailController),
                  const SizedBox(height: 20),
                  _buildTextField('Password', Icons.lock_outline,
                      controller: _passController, isPass: true),

                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _showResetPasswordDialog,
                      child: Text('Forgot Password?',
                          style: TextStyle(
                              color: isDark ? _accent : _mid)),
                    ),
                  ),
                  const SizedBox(height: 10),

                  SizedBox(
                    width: double.infinity, height: 55,
                    child: ElevatedButton(
                      onPressed: _handleLogin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isDark ? _accent :const Color.fromARGB(255, 21, 81, 56),
                        foregroundColor: isDark ? _dark : Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      // FIX: removed hardcoded Colors.white — use foregroundColor
                      child: const Text('Login',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 20),

                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text("Don't have an account? ",
                        style: TextStyle(
                            color: isDark ? Colors.white54 : Colors.black87)),
                    GestureDetector(
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(
                              builder: (_) => const SignUpScreen())),
                      child: Text('Sign Up',
                          style: TextStyle(
                              color: isDark ? _accent : _mid,
                              fontWeight: FontWeight.bold)),
                    ),
                  ]),
                  const SizedBox(height: 40),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _buildTextField(String label, IconData icon,
      {required TextEditingController controller, bool isPass = false}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextField(
      controller: controller,
      // ── use _obscurePass for password field, always visible for others ──────
      obscureText: isPass ? _obscurePass : false,
      style: TextStyle(color: isDark ? Colors.white : Colors.black),
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: isDark ? _accent : _mid),
        labelText: label,
        labelStyle: TextStyle(color: isDark ? Colors.white54 : Colors.grey),
        filled: isDark,
        fillColor: isDark ? Colors.white.withValues(alpha: 0.05) : null,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
              color: isDark ? Colors.white24 : Colors.grey),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
              color: isDark ? _accent : _mid, width: 2),
        ),
        // ── eye icon only on password field ────────────────────────────────────
        suffixIcon: isPass
            ? IconButton(
                icon: Icon(
                  _obscurePass
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: isDark ? _accent : _mid,
                ),
                onPressed: () => setState(() => _obscurePass = !_obscurePass),
              )
            : null,
      ),
    );
  }
}

class _DotsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..style = PaintingStyle.fill;
    const spacing = 26.0;
    for (double x = 0; x < size.width + spacing; x += spacing) {
      for (double y = 0; y < size.height + spacing; y += spacing) {
        canvas.drawCircle(Offset(x, y), 2.2, paint);
      }
    }
  }
  @override
  bool shouldRepaint(_) => false;
}