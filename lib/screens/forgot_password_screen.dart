// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_components.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _auth = AuthService();
  bool _loading = false;
  String? _error;
  String? _success;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
      _success = null;
    });
    try {
      await _auth.sendPasswordResetEmail(email: _email.text);
      if (mounted) {
        setState(
          () => _success = 'If an account exists for this email, a password reset link will arrive shortly.',
        );
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = authErrorMessage(
            error,
            fallback: 'We could not send the reset email. Please try again.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String? _emailValidation(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Enter your email address.';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => AuthPage(
    title: 'Reset your password',
    subtitle:
        'Enter the email linked to your account and we will send a reset link.',
    onBack: () => Navigator.of(context).pop(),
    child: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_error != null) ...[
            AuthNotice(message: _error!),
            const SizedBox(height: 16),
          ],
          if (_success != null) ...[
            AuthNotice(message: _success!, isSuccess: true),
            const SizedBox(height: 16),
          ],
          AuthTextField(
            controller: _email,
            label: 'Email address',
            hint: 'you@example.com',
            prefixIcon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            validator: _emailValidation,
          ),
          const SizedBox(height: 22),
          PrimaryAuthButton(
            label: 'Send reset link',
            isLoading: _loading,
            onPressed: _submit,
          ),
          const SizedBox(height: 18),
          Center(
            child: TextButton.icon(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back_rounded, size: 18),
              label: const Text('Back to sign in'),
              style: TextButton.styleFrom(foregroundColor: AppTheme.blue),
            ),
          ),
        ],
      ),
    ),
  );
}
