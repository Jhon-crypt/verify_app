import 'dart:convert';
import 'package:http/http.dart' as http;

class WebhookService {
  static const String baseUrl = 'https://webhookapp.vercel.app';

  /// Get all webhook events
  Future<List<Map<String, dynamic>>> getAllEvents() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/events'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final events = data['events'] as List<dynamic>? ?? [];
        return events.map((e) => e as Map<String, dynamic>).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  /// Get specific event by session ID
  Future<Map<String, dynamic>?> getEventBySessionId(String sessionId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/events/$sessionId'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Check health of webhook service
  Future<bool> checkHealth() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/health'),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}

