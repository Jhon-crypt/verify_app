import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/verification_result.dart';
import '../models/user.dart';
import 'home_screen.dart';

class VerificationResultScreen extends StatelessWidget {
  final VerificationResult result;
  final User user;

  const VerificationResultScreen({
    super.key,
    required this.result,
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    final isPassed = result.isPassed;
    final color = isPassed ? Colors.green : Colors.red;
    final icon = isPassed ? Icons.check_circle : Icons.error;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Verification Result'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 20),
            // Status Icon
            Center(
              child: Icon(
                icon,
                size: 120,
                color: color,
              ),
            ),
            const SizedBox(height: 24),
            // Status Text
            Center(
              child: Text(
                isPassed ? 'Verification Passed!' : 'Verification Failed',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
            const SizedBox(height: 8),
            if (result.completedAt != null)
              Center(
                child: Text(
                  'Completed: ${_formatDate(result.completedAt!)}',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
              ),
            const SizedBox(height: 32),
            // Session Info Card
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Session Information',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Divider(height: 24),
                    _buildDetailRow('Session ID', result.sessionId),
                    if (result.customerId != null) ...[
                      const SizedBox(height: 16),
                      _buildDetailRow('Customer ID', result.customerId!),
                    ],
                    const SizedBox(height: 16),
                    _buildDetailRow('Status', result.status?.toUpperCase() ?? 'Unknown'),
                    if (result.completedAt != null) ...[
                      const SizedBox(height: 16),
                      _buildDetailRow('Completed At', _formatDate(result.completedAt!)),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Verification Result Details
            if (result.verificationResult != null) ...[
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Verification Details',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Divider(height: 24),
                      if (result.verificationResult!['overall_score'] != null)
                        _buildDetailRow(
                          'Overall Score',
                          '${result.verificationResult!['overall_score']}%',
                        ),
                      if (result.verificationResult!['matches'] != null) ...[
                        const SizedBox(height: 16),
                        const Text(
                          'Match Results:',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ..._buildMatchResults(
                          result.verificationResult!['matches'] as Map<String, dynamic>,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            // Customer Data
            if (result.customerData != null) ...[
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Customer Information',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Divider(height: 24),
                      ..._buildCustomerData(result.customerData!),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            // Action Button
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (context) => HomeScreen(user: user),
                  ),
                  (route) => false,
                );
              },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: color,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'Continue to Home',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            '$label:',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 16),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildMatchResults(Map<String, dynamic> matches) {
    return matches.entries.map((entry) {
      final matchData = entry.value as Map<String, dynamic>;
      final score = matchData['score'] ?? 'N/A';
      final status = matchData['status'] ?? 'Unknown';
      
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            Expanded(
              child: Text(
                _formatMatchName(entry.key),
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
            Text(
              '$score%',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: status == 'matched' ? Colors.green.shade100 : Colors.red.shade100,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                status.toUpperCase(),
                style: TextStyle(
                  color: status == 'matched' ? Colors.green.shade800 : Colors.red.shade800,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      );
    }).toList();
  }

  List<Widget> _buildCustomerData(Map<String, dynamic> customerData) {
    final widgets = <Widget>[];
    
    if (customerData['full_name'] != null) {
      widgets.add(_buildDetailRow('Full Name', customerData['full_name']));
      widgets.add(const SizedBox(height: 16));
    }
    if (customerData['email'] != null) {
      widgets.add(_buildDetailRow('Email', customerData['email']));
      widgets.add(const SizedBox(height: 16));
    }
    if (customerData['phone'] != null) {
      widgets.add(_buildDetailRow('Phone', customerData['phone']));
      widgets.add(const SizedBox(height: 16));
    }
    if (customerData['date_of_birth'] != null) {
      widgets.add(_buildDetailRow('Date of Birth', customerData['date_of_birth']));
      widgets.add(const SizedBox(height: 16));
    }
    if (customerData['verification_level'] != null) {
      widgets.add(_buildDetailRow('Verification Level', customerData['verification_level']));
      widgets.add(const SizedBox(height: 16));
    }
    if (customerData['verified_at'] != null) {
      widgets.add(_buildDetailRow('Verified At', _formatDate(customerData['verified_at'])));
    }

    return widgets;
  }

  String _formatMatchName(String key) {
    return key
        .split('_')
        .map((word) => word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      return DateFormat('MMMM dd, yyyy - hh:mm a').format(date);
    } catch (e) {
      return dateString;
    }
  }
}

