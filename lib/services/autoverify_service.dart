import 'dart:convert';
import 'package:http/http.dart' as http;

class AutoVerifyService {
  static const String baseUrl = 'https://demo-autoverify.vercel.app';
  static const String configurationId = '2c9300ee-0910-453b-b9e6-cfa9993cc35f';
  static const String apiKey = 'ak_96fe2da5cda3d27105358e18d42c2da7782c111a8ad3456859a8c2c3830153d9';

  static Future<Map<String, dynamic>> initiateVerificationSession({
    required String firstName,
    required String middleName,
    required String lastName,
    required String email,
    required String phone,
    required String dateOfBirth,
    required String address,
    String? webhookUrl,
  }) async {
    // Convert date from yyyy-MM-dd to MM-dd-yyyy format
    final dateParts = dateOfBirth.split('-');
    final formattedDate = '${dateParts[1]}-${dateParts[2]}-${dateParts[0]}';

    final payload = {
      'configuration_id': configurationId,
      'redirect': 'true',
      'user_data': {
        'first_name': firstName,
        'middle_name': middleName,
        'last_name': lastName,
        'email': email,
        'phone': phone,
        'date_of_birth': formattedDate,
        'address': address,
      },
      if (webhookUrl != null) 'webhook_url': webhookUrl,
    };

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/v1/verification/sessions'),
        headers: {
          'Content-Type': 'application/json',
          'x-api-key': apiKey,
        },
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data;
      } else {
        throw Exception('Failed to initiate verification: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      throw Exception('Error initiating verification: $e');
    }
  }
}

