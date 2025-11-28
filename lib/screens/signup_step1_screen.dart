import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import '../models/signup_data.dart';
import '../database/database_helper.dart';
import 'signup_step2_screen.dart';

class SignupStep1Screen extends StatefulWidget {
  final SignupData? signupData;

  const SignupStep1Screen({super.key, this.signupData});

  @override
  State<SignupStep1Screen> createState() => _SignupStep1ScreenState();
}

class _SignupStep1ScreenState extends State<SignupStep1Screen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _middleNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  late SignupData _signupData;

  @override
  void initState() {
    super.initState();
    _clearStorage();
    _signupData = widget.signupData ?? SignupData();
    _firstNameController.text = _signupData.firstName ?? '';
    _middleNameController.text = _signupData.middleName ?? '';
    _lastNameController.text = _signupData.lastName ?? '';
  }

  Future<void> _clearStorage() async {
    try {
      final deletedCount = await DatabaseHelper.instance.clearAllUsers();
      developer.log(
        'Storage cleared: $deletedCount user(s) deleted from database',
        name: 'SignupStep1Screen',
      );
      debugPrint('✅ Storage cleared: $deletedCount user(s) deleted from database');
    } catch (e) {
      developer.log(
        'Error clearing storage: $e',
        name: 'SignupStep1Screen',
        error: e,
      );
      debugPrint('❌ Error clearing storage: $e');
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _middleNameController.dispose();
    _lastNameController.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_formKey.currentState!.validate()) {
      _signupData.firstName = _firstNameController.text.trim();
      _signupData.middleName = _middleNameController.text.trim();
      _signupData.lastName = _lastNameController.text.trim();

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => SignupStep2Screen(signupData: _signupData),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Verify App - Sign Up'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                Icons.person_add,
                size: 80,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 16),
              const Text(
                'Personal Information',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Step 1 of 3',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              TextFormField(
                controller: _firstNameController,
                decoration: const InputDecoration(
                  labelText: 'First Name',
                  prefixIcon: Icon(Icons.person),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your first name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _middleNameController,
                decoration: const InputDecoration(
                  labelText: 'Middle Name',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your middle name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _lastNameController,
                decoration: const InputDecoration(
                  labelText: 'Last Name',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your last name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _nextStep,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Next',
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

