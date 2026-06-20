// import 'package:flutter/material.dart';
// import 'package:http/http.dart' as http;
// import 'dart:convert';
// import 'login_screen.dart';
// import 'otp_screen.dart';
// import '../config.dart';

// class SignUpScreen extends StatefulWidget {
//   const SignUpScreen({super.key});
//   @override
//   State<SignUpScreen> createState() => _SignUpScreenState();
// }

// class _SignUpScreenState extends State<SignUpScreen>
//     with SingleTickerProviderStateMixin {
//   final TextEditingController _nameController   = TextEditingController();
//   final TextEditingController _emailController  = TextEditingController();
//   final TextEditingController _passController   = TextEditingController();
//   final TextEditingController _rePassController = TextEditingController();

//   final FocusNode _nameFocus   = FocusNode();
//   final FocusNode _emailFocus  = FocusNode();
//   final FocusNode _passFocus   = FocusNode();
//   final FocusNode _rePassFocus = FocusNode();

//   String? _nameError;
//   String? _emailError;
//   String? _passError;
//   String? _rePassError;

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

//     _nameFocus.addListener(()   { if (!_nameFocus.hasFocus)   _validateName();       });
//     _emailFocus.addListener(()  { if (!_emailFocus.hasFocus)  _validateEmail();      });
//     _passFocus.addListener(()   { if (!_passFocus.hasFocus)   _validatePassword();   });
//     _rePassFocus.addListener(() { if (!_rePassFocus.hasFocus) _validateRePassword(); });
//   }

//   @override
//   void dispose() {
//     _animCtrl.dispose();
//     _nameController.dispose();
//     _emailController.dispose();
//     _passController.dispose();
//     _rePassController.dispose();
//     _nameFocus.dispose();
//     _emailFocus.dispose();
//     _passFocus.dispose();
//     _rePassFocus.dispose();
//     super.dispose();
//   }

//   void _validateName() {
//     final name = _nameController.text.trim();
//     setState(() {
//       if (name.isEmpty)                                        _nameError = 'Full name is required';
//       else if (name.length < 3)                                _nameError = 'Name must be at least 3 characters';
//       else if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(name))       _nameError = 'Name can only contain letters';
//       else                                                     _nameError = null;
//     });
//   }

//   void _validateEmail() {
//     final email = _emailController.text.trim();
//     setState(() {
//       if (email.isEmpty)                                                      _emailError = 'Email address is required';
//       else if (!RegExp(r'^[\w-.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email))  _emailError = 'Enter a valid email address';
//       else                                                                    _emailError = null;
//     });
//   }

//   void _validatePassword() {
//     final pass = _passController.text.trim();
//     setState(() {
//       if (pass.isEmpty)                                 _passError = 'Password is required';
//       else if (pass.length < 6)                         _passError = 'Password must be at least 6 characters';
//       else if (!RegExp(r'(?=.*[0-9])').hasMatch(pass))  _passError = 'Password must contain at least one number';
//       else                                              _passError = null;
//     });
//     if (_rePassController.text.isNotEmpty) _validateRePassword();
//   }

//   void _validateRePassword() {
//     final rePass = _rePassController.text.trim();
//     setState(() {
//       if (rePass.isEmpty)                             _rePassError = 'Please confirm your password';
//       else if (rePass != _passController.text.trim()) _rePassError = 'Passwords do not match';
//       else                                            _rePassError = null;
//     });
//   }

//   bool _allFieldsValid() {
//     _validateName(); _validateEmail();
//     _validatePassword(); _validateRePassword();
//     return _nameError == null && _emailError == null &&
//            _passError == null && _rePassError == null;
//   }

//   Future<void> _handleSignUp() async {
//     if (!_allFieldsValid()) return;
//     _showLoadingDialog('Sending Verification Code...');
//     try {
//       final response = await http.post(
//         Uri.parse('${AppConfig.baseUrl}/send-otp'),
//         headers: {'Content-Type': 'application/json'},
//         body: jsonEncode({'email': _emailController.text.trim()}),
//       ).timeout(const Duration(seconds: 15));
//       if (!mounted) return;
//       Navigator.pop(context);
//       final data = jsonDecode(response.body);
//       if (response.statusCode == 200) {
//         _showSnackbar('Code sent! Check your inbox', isError: false);
//         Navigator.push(context, MaterialPageRoute(
//           builder: (context) => OTPScreen(
//             fullName: _nameController.text.trim(),
//             email:    _emailController.text.trim(),
//             password: _passController.text.trim(),
//           ),
//         ));
//       } else {
//         _showSnackbar(data['error'] ?? 'Failed to send code', isError: true);
//       }
//     } catch (e) {
//       if (!mounted) return;
//       Navigator.pop(context);
//       _showSnackbar('Server Connection Failed. Check your IP address.', isError: true);
//     }
//   }

//   // FIX: was Colors.green — now uses _mid
//   void _showSnackbar(String message, {required bool isError}) {
//     ScaffoldMessenger.of(context).showSnackBar(SnackBar(
//       content: Text(message),
//       backgroundColor: isError ? Colors.redAccent : _mid,
//       behavior: SnackBarBehavior.floating,
//     ));
//   }

//   // FIX: loading dialog now uses isDark
//   void _showLoadingDialog(String message) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;
//     showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (context) => Dialog(
//         backgroundColor: Colors.transparent,
//         elevation: 0,
//         child: Container(
//           padding: const EdgeInsets.all(30),
//           decoration: BoxDecoration(
//             color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
//             borderRadius: BorderRadius.circular(20),
//           ),
//           child: Column(mainAxisSize: MainAxisSize.min, children: [
//             CircularProgressIndicator(color: isDark ? _accent : _mid),
//             const SizedBox(height: 25),
//             Text(message,
//                 style: TextStyle(
//                     color: isDark ? Colors.white : _dark,
//                     fontSize: 16)),
//           ]),
//         ),
//       ),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;

//     return Scaffold(
//       // FIX: dark mode background
//       backgroundColor: Theme.of(context).scaffoldBackgroundColor,
//       body: Stack(children: [

//         // FIX: panel gradient uses isDark
//         Positioned(
//           top: 0, left: 0, right: 0,
//           height: MediaQuery.of(context).size.height * 0.32,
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
//           height: MediaQuery.of(context).size.height * 0.32,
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
//             padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 80),
//             child: SlideTransition(
//               position: _slideAnim,
//               child: FadeTransition(
//                 opacity: _fadeAnim,
//                 child: Column(children: [
//                   const Icon(Icons.eco_rounded,
//                       size: 100, color: Colors.white),
//                   const Text('Nutrigen',
//                       style: TextStyle(
//                           fontSize: 36,
//                           fontWeight: FontWeight.bold,
//                           color: Colors.white)),
//                   Text('Your Smart AI Diet Advisor',
//                       style: TextStyle(
//                           color: const Color(0xFF52B788).withValues(alpha: 0.9))),
//                   const SizedBox(height: 50),

//                   _buildField('Full Name',        Icons.person_outline,
//                       _nameController,   _nameFocus,   errorText: _nameError),
//                   const SizedBox(height: 20),
//                   _buildField('Email Address',    Icons.email_outlined,
//                       _emailController,  _emailFocus,  errorText: _emailError),
//                   const SizedBox(height: 20),
//                   _buildField('Password',         Icons.lock_outline,
//                       _passController,   _passFocus,
//                       isPass: true, errorText: _passError),
//                   const SizedBox(height: 20),
//                   _buildField('Confirm Password', Icons.lock_reset,
//                       _rePassController, _rePassFocus,
//                       isPass: true, errorText: _rePassError),

//                   const SizedBox(height: 40),

//                   SizedBox(
//                     width: double.infinity, height: 55,
//                     child: ElevatedButton(
//                       onPressed: _handleSignUp,
//                       style: ElevatedButton.styleFrom(
//                         // FIX: dark mode button color
//                         backgroundColor: isDark ? _accent : const Color.fromARGB(255, 21, 81, 56),
//                         foregroundColor: isDark ? _dark : Colors.white,
//                         shape: RoundedRectangleBorder(
//                             borderRadius: BorderRadius.circular(10)),
//                       ),
//                       child: const Text('Continue',
//                           style: TextStyle(
//                               fontSize: 18,
//                               fontWeight: FontWeight.bold)),
//                     ),
//                   ),

//                   const SizedBox(height: 20),

//                   Row(mainAxisAlignment: MainAxisAlignment.center, children: [
//                     Text('Already have an account? ',
//                         style: TextStyle(
//                             // FIX: dark mode text color
//                             color: isDark ? Colors.white54 : Colors.black87)),
//                     TextButton(
//                       onPressed: () => Navigator.pushReplacement(context,
//                           MaterialPageRoute(
//                               builder: (context) => const LoginScreen())),
//                       child: Text('Login',
//                           style: TextStyle(
//                               // FIX: dark mode link color
//                               color: isDark ? _accent : _mid,
//                               fontWeight: FontWeight.bold)),
//                     ),
//                   ]),
//                 ]),
//               ),
//             ),
//           ),
//         ),
//       ]),
//     );
//   }

//   // FIX: _buildField now handles dark mode
//   Widget _buildField(String label, IconData icon,
//       TextEditingController controller, FocusNode focusNode,
//       {bool isPass = false, String? errorText}) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;
//     return TextField(
//       controller: controller,
//       focusNode: focusNode,
//       obscureText: isPass,
//       style: TextStyle(color: isDark ? Colors.white : _dark),
//       decoration: InputDecoration(
//         labelText: label,
//         labelStyle: TextStyle(color: isDark ? Colors.white54 : Colors.grey),
//         prefixIcon: Icon(icon, color: isDark ? _accent : _mid),
//         errorText: errorText,
//         filled: isDark,
//         fillColor: isDark ? Colors.white.withValues(alpha: 0.05) : null,
//         border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
//         enabledBorder: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(10),
//             borderSide: BorderSide(
//                 color: isDark ? Colors.white24 : Colors.grey)),
//         focusedBorder: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(10),
//             borderSide: BorderSide(
//                 color: isDark ? _accent : _mid, width: 2)),
//         errorBorder: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(10),
//             borderSide: const BorderSide(color: Colors.redAccent)),
//         focusedErrorBorder: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(10),
//             borderSide: const BorderSide(color: Colors.redAccent, width: 2)),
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
import 'login_screen.dart';
import 'otp_screen.dart';
import '../config.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});
  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _nameController   = TextEditingController();
  final TextEditingController _emailController  = TextEditingController();
  final TextEditingController _passController   = TextEditingController();
  final TextEditingController _rePassController = TextEditingController();

  final FocusNode _nameFocus   = FocusNode();
  final FocusNode _emailFocus  = FocusNode();
  final FocusNode _passFocus   = FocusNode();
  final FocusNode _rePassFocus = FocusNode();

  String? _nameError;
  String? _emailError;
  String? _passError;
  String? _rePassError;

  // ── eye toggles ─────────────────────────────────────────────────────────────
  bool _obscurePass   = true;
  bool _obscureRePass = true;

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

    _nameFocus.addListener(()   { if (!_nameFocus.hasFocus)   _validateName();       });
    _emailFocus.addListener(()  { if (!_emailFocus.hasFocus)  _validateEmail();      });
    _passFocus.addListener(()   { if (!_passFocus.hasFocus)   _validatePassword();   });
    _rePassFocus.addListener(() { if (!_rePassFocus.hasFocus) _validateRePassword(); });
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passController.dispose();
    _rePassController.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    _passFocus.dispose();
    _rePassFocus.dispose();
    super.dispose();
  }

  void _validateName() {
    final name = _nameController.text.trim();
    setState(() {
      if (name.isEmpty)                                        _nameError = 'Full name is required';
      else if (name.length < 3)                                _nameError = 'Name must be at least 3 characters';
      else if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(name))       _nameError = 'Name can only contain letters';
      else                                                     _nameError = null;
    });
  }

  void _validateEmail() {
    final email = _emailController.text.trim();
    setState(() {
      if (email.isEmpty)                                                      _emailError = 'Email address is required';
      else if (!RegExp(r'^[\w-.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email))  _emailError = 'Enter a valid email address';
      else                                                                    _emailError = null;
    });
  }

  void _validatePassword() {
    final pass = _passController.text.trim();
    setState(() {
      if (pass.isEmpty)                                 _passError = 'Password is required';
      else if (pass.length < 6)                         _passError = 'Password must be at least 6 characters';
      else if (!RegExp(r'(?=.*[0-9])').hasMatch(pass))  _passError = 'Password must contain at least one number';
      else                                              _passError = null;
    });
    if (_rePassController.text.isNotEmpty) _validateRePassword();
  }

  void _validateRePassword() {
    final rePass = _rePassController.text.trim();
    setState(() {
      if (rePass.isEmpty)                             _rePassError = 'Please confirm your password';
      else if (rePass != _passController.text.trim()) _rePassError = 'Passwords do not match';
      else                                            _rePassError = null;
    });
  }

  bool _allFieldsValid() {
    _validateName(); _validateEmail();
    _validatePassword(); _validateRePassword();
    return _nameError == null && _emailError == null &&
           _passError == null && _rePassError == null;
  }

  Future<void> _handleSignUp() async {
    if (!_allFieldsValid()) return;
    _showLoadingDialog('Sending Verification Code...');
    try {
      final response = await http.post(
        Uri.parse('${AppConfig.baseUrl}/send-otp'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': _emailController.text.trim()}),
      ).timeout(const Duration(seconds: 15));
      if (!mounted) return;
      Navigator.pop(context);
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        _showSnackbar('Code sent! Check your inbox', isError: false);
        Navigator.push(context, MaterialPageRoute(
          builder: (context) => OTPScreen(
            fullName: _nameController.text.trim(),
            email:    _emailController.text.trim(),
            password: _passController.text.trim(),
          ),
        ));
      } else {
        _showSnackbar(data['error'] ?? 'Failed to send code', isError: true);
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      _showSnackbar('Server Connection Failed. Check your IP address.', isError: true);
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

  // FIX: loading dialog now uses isDark
  void _showLoadingDialog(String message) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          padding: const EdgeInsets.all(30),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            CircularProgressIndicator(color: isDark ? _accent : _mid),
            const SizedBox(height: 25),
            Text(message,
                style: TextStyle(
                    color: isDark ? Colors.white : _dark,
                    fontSize: 16)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      // FIX: dark mode background
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(children: [

        // FIX: panel gradient uses isDark
        Positioned(
          top: 0, left: 0, right: 0,
          height: MediaQuery.of(context).size.height * 0.32,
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
          height: MediaQuery.of(context).size.height * 0.32,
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
            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 80),
            child: SlideTransition(
              position: _slideAnim,
              child: FadeTransition(
                opacity: _fadeAnim,
                child: Column(children: [
                  const Icon(Icons.eco_rounded,
                      size: 100, color: Colors.white),
                  const Text('Nutrigen',
                      style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: Colors.white)),
                  Text('Your Smart AI Diet Advisor',
                      style: TextStyle(
                          color: const Color(0xFF52B788).withValues(alpha: 0.9))),
                  const SizedBox(height: 50),

                  _buildField('Full Name',        Icons.person_outline,
                      _nameController,   _nameFocus,   errorText: _nameError),
                  const SizedBox(height: 20),
                  _buildField('Email Address',    Icons.email_outlined,
                      _emailController,  _emailFocus,  errorText: _emailError),
                  const SizedBox(height: 20),
                  _buildField('Password',         Icons.lock_outline,
                      _passController,   _passFocus,
                      isPass: true, errorText: _passError),
                  const SizedBox(height: 20),
                  _buildField('Confirm Password', Icons.lock_reset,
                      _rePassController, _rePassFocus,
                      isPass: true, isRePass: true, errorText: _rePassError),

                  const SizedBox(height: 40),

                  SizedBox(
                    width: double.infinity, height: 55,
                    child: ElevatedButton(
                      onPressed: _handleSignUp,
                      style: ElevatedButton.styleFrom(
                        // FIX: dark mode button color
                        backgroundColor: isDark ? _accent : const Color.fromARGB(255, 21, 81, 56),
                        foregroundColor: isDark ? _dark : Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text('Continue',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold)),
                    ),
                  ),

                  const SizedBox(height: 20),

                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text('Already have an account? ',
                        style: TextStyle(
                            // FIX: dark mode text color
                            color: isDark ? Colors.white54 : Colors.black87)),
                    TextButton(
                      onPressed: () => Navigator.pushReplacement(context,
                          MaterialPageRoute(
                              builder: (context) => const LoginScreen())),
                      child: Text('Login',
                          style: TextStyle(
                              // FIX: dark mode link color
                              color: isDark ? _accent : _mid,
                              fontWeight: FontWeight.bold)),
                    ),
                  ]),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  // FIX: _buildField now handles dark mode + eye toggle for password fields
  Widget _buildField(String label, IconData icon,
      TextEditingController controller, FocusNode focusNode,
      {bool isPass = false, bool isRePass = false, String? errorText}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // pick the right obscure state and toggle for each password field
    final obscure = isPass
        ? (isRePass ? _obscureRePass : _obscurePass)
        : false;
    return TextField(
      controller: controller,
      focusNode: focusNode,
      obscureText: obscure,
      style: TextStyle(color: isDark ? Colors.white : _dark),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: isDark ? Colors.white54 : Colors.grey),
        prefixIcon: Icon(icon, color: isDark ? _accent : _mid),
        errorText: errorText,
        filled: isDark,
        fillColor: isDark ? Colors.white.withValues(alpha: 0.05) : null,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(
                color: isDark ? Colors.white24 : Colors.grey)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(
                color: isDark ? _accent : _mid, width: 2)),
        errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Colors.redAccent)),
        focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Colors.redAccent, width: 2)),
        // ── eye icon only on password fields ────────────────────────────────
        suffixIcon: isPass
            ? IconButton(
                icon: Icon(
                  obscure
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: isDark ? _accent : _mid,
                ),
                onPressed: () => setState(() {
                  if (isRePass) {
                    _obscureRePass = !_obscureRePass;
                  } else {
                    _obscurePass = !_obscurePass;
                  }
                }),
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