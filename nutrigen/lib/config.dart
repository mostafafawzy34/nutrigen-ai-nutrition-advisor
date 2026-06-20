class AppConfig {
  // Node.js backend (auth, daily entries, user profile)
  static const String baseUrl = 'http://192.168.100.71:8080/api';

  // Python AI server (meal plan generation, predict, followup)
  static const String aiBaseUrl = 'http://192.168.100.71:8000';
}
