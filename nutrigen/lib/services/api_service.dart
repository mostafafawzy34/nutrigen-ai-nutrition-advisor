import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // Use http://10.0.2.2:8080 for Android Emulator
  // Use your computer's IP (e.g., http://192.168.1.5:8080) for real phone
  static const String baseUrl = "http://localhost:8080/api";

  // 1. Request the OTP email
  static Future<Map<String, dynamic>> sendOTP(String email) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/send-otp'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"email": email}),
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {"error": "Connection failed"};
    }
  }

  // 2. Final Signup (Sends user data + the OTP for verification)
  static Future<Map<String, dynamic>> signupUser({
    required String fullName,
    required String email,
    required String password,
    required String otp,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/signup'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "fullName": fullName,
          "email": email,
          "password": password,
          "otp": otp,
        }),
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {"error": "Signup failed"};
    }
  }
}