import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // ── Default IP (same as your original) ─────────────────────────────────────
  static String _baseUrl = 'https://formai-backend-dxvn.onrender.com';

  /// Called once in main() — restores whatever the user saved in Settings.
  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('server_url');
    if (saved != null && saved.isNotEmpty) _baseUrl = saved;
  }

  /// Read-only getter — used by upload_video.dart: ApiService.baseUrl
  static String get baseUrl => _baseUrl;

  /// Saves a new URL from SettingsScreen.
  static Future<void> setBaseUrl(String url) async {
    _baseUrl = url.endsWith('/') ? url.substring(0, url.length - 1) : url;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('server_url', _baseUrl);
  }

  /// Pings /health — used by SettingsScreen Test button.
  static Future<bool> testConnection(String url) async {
    try {
      final clean = url.endsWith('/') ? url.substring(0, url.length - 1) : url;
      final res = await http
          .get(Uri.parse('$clean/health'))
          .timeout(const Duration(seconds: 5));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // ── sendMessage — exact same signature as your original ────────────────────
  static Future<String> sendMessage(String message,
      {String type = 'nutrition'}) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/chat'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'message': message, 'type': type}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['reply'] as String? ?? 'No reply received';
      } else {
        return 'Server error: ${response.statusCode}';
      }
    } catch (e) {
      return 'Connection error — check Settings for correct server IP.';
    }
  }
}
