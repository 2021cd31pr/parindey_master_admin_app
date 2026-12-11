import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/api_service.dart';
import '../theme/app_theme.dart';

class AdminLoginScreen extends StatefulWidget {
  final VoidCallback onAuthenticated;

  const AdminLoginScreen({super.key, required this.onAuthenticated});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final ApiService _apiService = ApiService();
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  bool _otpSent = false;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp({bool resend = false}) async {
    final phone = _phoneController.text.trim();
    if (resend) {
      if (!RegExp(r'^\+?[1-9]\d{9,14}$').hasMatch(phone)) {
        setState(
          () => _errorMessage = 'Enter a valid registered admin phone number',
        );
        return;
      }
    } else if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      await _apiService.sendAdminLoginOtp(phone);
      if (mounted) setState(() => _otpSent = true);
    } catch (e) {
      if (mounted) setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _verifyOtp() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      await _apiService.verifyAdminLoginOtp(
        phone: _phoneController.text,
        otp: _otpController.text,
      );
      if (mounted) widget.onAuthenticated();
    } catch (e) {
      if (mounted) setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              color: AppTheme.surfaceColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.bolt,
                        color: AppTheme.secondaryAccent,
                        size: 42,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'PARINDEY',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Master Admin Sign In',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 24),
                      TextFormField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Registered admin phone',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                        validator: (value) {
                          final phone = value?.trim() ?? '';
                          return RegExp(r'^\+?[1-9]\d{9,14}$').hasMatch(phone)
                              ? null
                              : 'Enter the phone number registered to an admin account';
                        },
                      ),
                      if (_otpSent) ...[
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _otpController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          maxLength: 6,
                          decoration: const InputDecoration(
                            labelText: 'Login OTP',
                            prefixIcon: Icon(Icons.lock_outline),
                            counterText: '',
                          ),
                          validator: (value) {
                            final otp = value?.trim() ?? '';
                            return RegExp(r'^\d{4,6}$').hasMatch(otp)
                                ? null
                                : 'Enter the OTP sent to your phone';
                          },
                        ),
                      ],
                      if (_errorMessage != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _errorMessage!,
                          style: const TextStyle(
                            color: AppTheme.errorText,
                            fontSize: 12,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        onPressed: _isLoading
                            ? null
                            : (_otpSent ? _verifyOtp : _sendOtp),
                        icon: _isLoading
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Icon(
                                _otpSent ? Icons.login : Icons.sms_outlined,
                                size: 18,
                              ),
                        label: Text(
                          _otpSent ? 'Verify & Sign In' : 'Send Login OTP',
                        ),
                      ),
                      if (_otpSent)
                        TextButton(
                          onPressed: _isLoading
                              ? null
                              : () => _sendOtp(resend: true),
                          child: const Text('Resend OTP'),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
