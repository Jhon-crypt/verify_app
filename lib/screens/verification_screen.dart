import 'package:flutter/material.dart';
import '../models/user.dart';
import '../services/autoverify_service.dart';
import 'verification_webview_screen.dart';

class VerificationScreen extends StatefulWidget {
  final User user;

  const VerificationScreen({super.key, required this.user});

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  bool _isLoading = false;

  Future<void> _startVerification() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final response = await AutoVerifyService.initiateVerificationSession(
        firstName: widget.user.firstName,
        middleName: widget.user.middleName,
        lastName: widget.user.lastName,
        email: widget.user.email,
        phone: widget.user.phone,
        dateOfBirth: widget.user.dateOfBirth,
        address: widget.user.address,
        webhookUrl: 'https://webhookapp.vercel.app/webhook/verification',
      );

      if (response['success'] == true && response['data'] != null) {
        final data = response['data'] as Map<String, dynamic>;
        final verificationUrl = data['verification_url'] as String;
        final sessionId = data['id'] as String?;

        if (mounted) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => VerificationWebViewScreen(
                verificationUrl: verificationUrl,
                user: widget.user,
                sessionId: sessionId ?? '',
              ),
            ),
          );
        }
      } else {
        throw Exception('Failed to get verification URL');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Verify App'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.verified_user,
                size: 120,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 32),
              const Text(
                'Identity Verification',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              const Text(
                "We're going to verify your identity with AutoVerify",
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.grey,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 48),
              ElevatedButton(
                onPressed: _isLoading ? null : _startVerification,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 48,
                    vertical: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(
                        'Start Verification',
                        style: TextStyle(fontSize: 16),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
