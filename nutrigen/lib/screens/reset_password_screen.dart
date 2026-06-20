import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../config.dart';

class ResetPasswordScreen extends StatefulWidget {
  final String email;
  const ResetPasswordScreen({super.key, required this.email});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final TextEditingController _newPassController     = TextEditingController();
  final TextEditingController _confirmPassController = TextEditingController();

  Future<void> _updatePassword() async {
    final newPass     = _newPassController.text.trim();
    final confirmPass = _confirmPassController.text.trim();

    if (newPass.isEmpty || confirmPass.isEmpty) {
      _showSnackbar('Please fill in all fields', isError: true);
      return;
    }
    if (newPass != confirmPass) {
      _showSnackbar('Passwords do not match', isError: true);
      return;
    }
    if (newPass.length < 6) {
      _showSnackbar('Password must be at least 6 characters', isError: true);
      return;
    }

    try {
      // ── FIXED: was hardcoded to wrong port 3000 — now uses AppConfig ────────
      final response = await http.post(
        Uri.parse('${AppConfig.baseUrl}/update-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email':       widget.email,
          'newPassword': newPass,
        }),
      ).timeout(const Duration(seconds: 10));

      if (!mounted) return;

      if (response.statusCode == 200) {
        _showSnackbar('Password updated successfully.', isError: false);
        Navigator.pop(context);
      } else {
        final data = jsonDecode(response.body);
        _showSnackbar(data['error'] ?? 'Update failed', isError: true);
      }
    } catch (e) {
      if (mounted) _showSnackbar('Connection error. Check your network.', isError: true);
    }
  }

  void _showSnackbar(String msg, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg,
          style: TextStyle(color: isError ? Colors.white : Colors.black)),
      backgroundColor: isError ? Colors.black : Colors.grey[300],
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isDark       = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark ? Colors.white : Colors.black;
    final fieldBg      = isDark ? const Color(0xFF1A1A1A) : Colors.white;
    final scaffoldBg   = isDark ? const Color(0xFF000000) : const Color(0xFFF5F5F5);

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: primaryColor, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 25.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              Text(
                'Reset\nPassword',
                style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                    color: primaryColor,
                    height: 1.1),
              ),
              const SizedBox(height: 15),
              Text(
                'Please enter a new password to secure your account.',
                style: TextStyle(
                    fontSize: 16,
                    color: isDark ? Colors.grey[400] : Colors.grey[600]),
              ),
              const SizedBox(height: 50),

              _buildField(
                controller: _newPassController,
                hint:    'New Password',
                icon:    Icons.lock_outline_rounded,
                isDark:  isDark,
                bgColor: fieldBg,
              ),
              const SizedBox(height: 20),
              _buildField(
                controller: _confirmPassController,
                hint:    'Confirm New Password',
                icon:    Icons.shield_outlined,
                isDark:  isDark,
                bgColor: fieldBg,
              ),

              const SizedBox(height: 40),

              GestureDetector(
                onTap: _updatePassword,
                child: Container(
                  width: double.infinity,
                  height: 60,
                  decoration: BoxDecoration(
                    color: primaryColor,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      if (!isDark)
                        BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 5))
                    ],
                  ),
                  child: Center(
                    child: Text(
                      'SAVE CHANGES',
                      style: TextStyle(
                          color: isDark ? Colors.black : Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 5),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('Back to login',
                      style: TextStyle(
                          color: isDark ? Colors.grey[600] : Colors.grey[400])),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required bool isDark,
    required Color bgColor,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
            color: isDark ? Colors.white10 : Colors.grey[300]!),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      child: TextField(
        controller: controller,
        obscureText: true,
        style: TextStyle(color: isDark ? Colors.white : Colors.black),
        decoration: InputDecoration(
          icon: Icon(icon,
              color: isDark ? Colors.grey[500] : Colors.grey[700]),
          hintText: hint,
          hintStyle: TextStyle(
              color: isDark ? Colors.grey[600] : Colors.grey[400]),
          border: InputBorder.none,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _newPassController.dispose();
    _confirmPassController.dispose();
    super.dispose();
  }
}