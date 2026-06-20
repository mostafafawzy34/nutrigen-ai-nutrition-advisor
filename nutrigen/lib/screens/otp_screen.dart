



// import 'package:flutter/material.dart';
// import 'package:http/http.dart' as http;
// import 'dart:convert';
// import 'dart:async';
// import 'package:shared_preferences/shared_preferences.dart';
// import 'complete_profile_screen.dart';
// import '../config.dart';

// class OTPScreen extends StatefulWidget {
//   final String fullName;
//   final String email;
//   final String password;

//   const OTPScreen({
//     super.key,
//     required this.fullName,
//     required this.email,
//     required this.password,
//   });

//   @override
//   State<OTPScreen> createState() => _OTPScreenState();
// }

// class _OTPScreenState extends State<OTPScreen> {
//   final TextEditingController _otpController = TextEditingController();

//   Timer? _timer;
//   int _start = 300;

//   // Matching the design accent color from the signup screen
//   static const _mid = Color(0xFF1A6B4A);

//   @override
//   void initState() {
//     super.initState();
//     startTimer();
//   }

//   void startTimer() {
//     _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
//       if (_start == 0) {
//         setState(() => timer.cancel());
//       } else {
//         setState(() => _start--);
//       }
//     });
//   }

//   String get timerText {
//     int minutes = _start ~/ 60;
//     int seconds = _start % 60;
//     return "$minutes:${seconds.toString().padLeft(2, '0')}";
//   }

//   Future<void> _verifyAndSignup() async {
//     if (_otpController.text.length < 6) {
//       _showSnackbar("Please enter the 6-digit code", isError: true);
//       return;
//     }

//     _showLoadingDialog();

//     try {
//       final response = await http.post(
//         Uri.parse('${AppConfig.baseUrl}/signup'),
//         headers: {"Content-Type": "application/json"},
//         body: jsonEncode({
//           "fullName": widget.fullName,
//           "email":    widget.email,
//           "password": widget.password,
//           "otp":      _otpController.text.trim(),
//         }),
//       );

//       if (!mounted) return;
//       Navigator.pop(context);

//       final responseData = jsonDecode(response.body);

//       if (response.statusCode == 201) {
//         final prefs = await SharedPreferences.getInstance();
//         if (responseData['user'] != null) {
//           await prefs.setString('userId',    responseData['user']['_id']);
//           await prefs.setString('userName',  responseData['user']['fullName']);
//           await prefs.setString('userEmail', responseData['user']['email']);
//         }

//         _showSnackbar("Account Verified & Created!", isError: false);

//         Navigator.pushAndRemoveUntil(
//           context,
//           MaterialPageRoute(builder: (context) => const CompleteProfileScreen()),
//           (route) => false,
//         );
//       } else {
//         _showSnackbar(responseData['error'] ?? "Invalid Code", isError: true);
//       }
//     } catch (e) {
//       if (!mounted) return;
//       Navigator.pop(context);
//       _showSnackbar("Server Connection Error", isError: true);
//     }
//   }

//   void _showSnackbar(String message, {required bool isError}) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text(message),
//         backgroundColor: isError ? Colors.redAccent : Colors.green,
//       ),
//     );
//   }

//   void _showLoadingDialog() {
//     showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (context) =>
//           const Center(child: CircularProgressIndicator(color: _mid)),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;

//     return Scaffold(
//       extendBodyBehindAppBar: true,
//       appBar: AppBar(
//         backgroundColor: Colors.transparent, 
//         elevation: 0,
//         leading: IconButton(
//           icon: Icon(Icons.arrow_back_ios_new_rounded, color: isDark ? Colors.white : Colors.black),
//           onPressed: () => Navigator.pop(context),
//         ),
//       ),
//       body: Stack(
//         children: [
//           // Background dot pattern exactly like the sign up page
//           Positioned.fill(
//             child: CustomPaint(painter: _DotsPainter()),
//           ),
//           // Full bleed content screen layout
//           SafeArea(
//             child: SingleChildScrollView(
//               physics: const BouncingScrollPhysics(),
//               padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 20),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.center,
//                 children: [
//                   const SizedBox(height: 40),
//                   const Icon(
//                     Icons.mark_email_read_outlined, 
//                     size: 80, 
//                     color: _mid
//                   ),
//                   const SizedBox(height: 25),
//                   const Text(
//                     "Verify Email", 
//                     style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)
//                   ),
//                   const SizedBox(height: 12),
//                   Text(
//                     "We sent a 6-digit code to:", 
//                     style: TextStyle(color: Colors.grey[600], fontSize: 15)
//                   ),
//                   const SizedBox(height: 4),
//                   Text(
//                     widget.email, 
//                     style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _mid)
//                   ),
//                   const SizedBox(height: 50),
//                   TextField(
//                     controller: _otpController,
//                     keyboardType: TextInputType.number,
//                     maxLength: 6,
//                     textAlign: TextAlign.center,
//                     style: const TextStyle(
//                       fontSize: 24,
//                       fontWeight: FontWeight.bold,
//                       letterSpacing: 20,
//                     ),
//                     decoration: InputDecoration(
//                       counterText: "",
//                       hintText: "000000",
//                       hintStyle: TextStyle(
//                         color: isDark ? Colors.white24 : Colors.grey[300],
//                         letterSpacing: 20,
//                       ),
//                       prefixIcon: const Icon(Icons.lock_outline, color: _mid),
//                       // Using the exact 10px rounded border configuration from sign up fields
//                       border: OutlineInputBorder(
//                         borderRadius: BorderRadius.circular(10),
//                       ),
//                       enabledBorder: OutlineInputBorder(
//                         borderRadius: BorderRadius.circular(10),
//                         borderSide: BorderSide(color: isDark ? Colors.white24 : Colors.grey[400]!),
//                       ),
//                       focusedBorder: OutlineInputBorder(
//                         borderRadius: BorderRadius.circular(10),
//                         borderSide: const BorderSide(color: _mid, width: 2),
//                       ),
//                     ),
//                   ),
//                   const SizedBox(height: 25),
//                   Row(
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     children: [
//                       const Icon(Icons.access_time, color: Colors.redAccent, size: 18),
//                       const SizedBox(width: 8),
//                       Text(
//                         "Code expires in: $timerText", 
//                         style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600)
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 50),
//                   SizedBox(
//                     width: double.infinity,
//                     height: 55,
//                     child: ElevatedButton(
//                       onPressed: _verifyAndSignup,
//                       style: ElevatedButton.styleFrom(
//                         backgroundColor: isDark ? Colors.white : Colors.black,
//                         shape: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(10),
//                         ),
//                         elevation: 0,
//                       ),
//                       child: Text(
//                         "Verify & Create Account",
//                         style: TextStyle(
//                           color: isDark ? Colors.black : Colors.white, 
//                           fontSize: 16,
//                           fontWeight: FontWeight.bold
//                         ),
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   @override
//   void dispose() {
//     _timer?.cancel();
//     _otpController.dispose();
//     super.dispose();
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
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'complete_profile_screen.dart';
import '../config.dart';

class OTPScreen extends StatefulWidget {
  final String fullName;
  final String email;
  final String password;

  const OTPScreen({
    super.key,
    required this.fullName,
    required this.email,
    required this.password,
  });

  @override
  State<OTPScreen> createState() => _OTPScreenState();
}

class _OTPScreenState extends State<OTPScreen> {
  final TextEditingController _otpController = TextEditingController();

  Timer? _timer;
  int _start = 300;

  static const _mid    = Color(0xFF1B4332);
  static const _accent = Color(0xFF52B788);

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) { timer.cancel(); return; }
      if (_start == 0) {
        setState(() => timer.cancel());
      } else {
        setState(() => _start--);
      }
    });
  }

  String get _timerText {
    final minutes = _start ~/ 60;
    final seconds = _start % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  Future<void> _verifyAndSignup() async {
    if (_otpController.text.length < 6) {
      _showSnackbar('Please enter the 6-digit code', isError: true);
      return;
    }

    _showLoadingDialog();

    try {
      final response = await http.post(
        Uri.parse('${AppConfig.baseUrl}/signup'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'fullName': widget.fullName,
          'email':    widget.email,
          'password': widget.password,
          'otp':      _otpController.text.trim(),
        }),
      ).timeout(const Duration(seconds: 15));

      if (!mounted) return;
      Navigator.pop(context); // close loading

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 201) {
        final prefs = await SharedPreferences.getInstance();
        if (responseData['user'] != null) {
          await prefs.setString('userId',    responseData['user']['_id']);
          await prefs.setString('userName',  responseData['user']['fullName']);
          await prefs.setString('userEmail', responseData['user']['email']);
        }

        _showSnackbar('Account Verified & Created!', isError: false);

        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
              builder: (context) => const CompleteProfileScreen()),
          (route) => false,
        );
      } else {
        _showSnackbar(responseData['error'] ?? 'Invalid Code', isError: true);
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      _showSnackbar('Server Connection Error', isError: true);
    }
  }

  // FIX: was Colors.green — now uses _mid
  void _showSnackbar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: isError ? Colors.redAccent : _mid,
      behavior: SnackBarBehavior.floating,
    ));
  }

  // FIX: loading dialog now has proper container with isDark support
  void _showLoadingDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Center(
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            CircularProgressIndicator(color: isDark ? _accent : _mid),
            const SizedBox(height: 16),
            Text('Verifying…',
                style: TextStyle(
                    decoration: TextDecoration.none,
                    fontSize: 15,
                    color: isDark ? Colors.white : Colors.black)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded,
              color: isDark ? Colors.white : Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(children: [
        // Dot pattern background
        Positioned.fill(
          child: CustomPaint(painter: _DotsPainter(isDark: isDark)),
        ),
        SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 40),
                Icon(Icons.mark_email_read_outlined,
                    size: 80,
                    color: isDark ? _accent : _mid),
                const SizedBox(height: 25),
                Text('Verify Email',
                    style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black)),
                const SizedBox(height: 12),
                Text('We sent a 6-digit code to:',
                    style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.grey[600],
                        fontSize: 15)),
                const SizedBox(height: 4),
                Text(widget.email,
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: isDark ? _accent : _mid)),
                const SizedBox(height: 50),
                TextField(
                  controller: _otpController,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 20,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: '000000',
                    hintStyle: TextStyle(
                      color: isDark ? Colors.white24 : Colors.grey[300],
                      letterSpacing: 20,
                    ),
                    prefixIcon: Icon(Icons.lock_outline,
                        color: isDark ? _accent : _mid),
                    filled: isDark,
                    fillColor: isDark
                        ? Colors.white.withValues(alpha: 0.05) : null,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                          color: isDark ? Colors.white24 : Colors.grey[400]!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                          color: isDark ? _accent : _mid, width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 25),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.access_time,
                      color: Colors.redAccent, size: 18),
                  const SizedBox(width: 8),
                  Text('Code expires in: $_timerText',
                      style: const TextStyle(
                          color: Colors.redAccent,
                          fontWeight: FontWeight.w600)),
                ]),
                const SizedBox(height: 50),
                SizedBox(
                  width: double.infinity, height: 55,
                  child: ElevatedButton(
                    onPressed: _verifyAndSignup,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark ? _accent : Colors.black,
                      foregroundColor: isDark ? Colors.black : Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      elevation: 0,
                    ),
                    child: const Text('Verify & Create Account',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ]),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    super.dispose();
  }
}

class _DotsPainter extends CustomPainter {
  final bool isDark;
  const _DotsPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = (isDark ? Colors.white : Colors.black)
          .withValues(alpha: 0.04)
      ..style = PaintingStyle.fill;
    const spacing = 26.0;
    for (double x = 0; x < size.width + spacing; x += spacing) {
      for (double y = 0; y < size.height + spacing; y += spacing) {
        canvas.drawCircle(Offset(x, y), 2.2, paint);
      }
    }
  }
  @override
  bool shouldRepaint(_DotsPainter old) => old.isDark != isDark;
}