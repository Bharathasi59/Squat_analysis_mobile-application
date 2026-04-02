import 'dart:convert';
import 'package:http/http.dart' as http;
 
class ApiService {
 
  static const String baseUrl = "http://172.31.67.229:8000"; // ← your IP kept
 
  // ✅ Added {String type = "nutrition"} — now nutrition_chat and rehab_chat
  //    can both pass the correct type instead of always hitting nutrition AI
  static Future<String> sendMessage(String message, {String type = "nutrition"}) async {
 
    try {
 
      final response = await http.post(
        Uri.parse("$baseUrl/chat"),
        headers: {
          "Content-Type": "application/json"
        },
        body: jsonEncode({
          "message": message,
          "type": type,   // ← was hardcoded "nutrition", now dynamic
        }),
      );
 
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data["reply"] as String? ?? "No reply received";
      } else {
        return "Server error: ${response.statusCode}";
      }
 
    } catch (e) {
      return "Connection error";
    }
  }
}