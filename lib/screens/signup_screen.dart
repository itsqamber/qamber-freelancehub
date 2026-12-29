// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../auth_service.dart';
import '../models/account_type.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_components.dart';
import 'auth_complete_screen.dart';
import 'login_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({this.accountType = AccountType.client, super.key});
  final AccountType accountType;

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _auth = AuthService();
  late AccountType _accountType = widget.accountType;
  bool _loading = false;
  bool _hidePassword = true;
  bool _hideConfirm = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _auth.signUp(email: _email.text, password: _password.text);
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => AuthCompleteScreen(accountType: _accountType),
        ),
        (_) => false,
      );
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = authErrorMessage(
            error,
            fallback: 'We could not create your account. Please try again.',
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
    title: 'Create your account',
    subtitle: 'Choose your path and get started in just a moment.',
    onBack: () => Navigator.of(context).maybePop(),
    child: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'I am joining as a',
            style: TextStyle(color: AppTheme.navy, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          AccountTypeSelector(
            value: _accountType,
            onChanged: (value) => setState(() => _accountType = value),
          ),
          const SizedBox(height: 20),
          if (_error != null) ...[
            AuthNotice(message: _error!),
            const SizedBox(height: 16),
          ],
          AuthTextField(
            controller: _email,
            label: 'Email address',
            hint: 'you@example.com',
            prefixIcon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            validator: _emailValidation,
          ),
          const SizedBox(height: 15),
          AuthTextField(
            controller: _password,
            label: 'Password',
            hint: 'At least 8 characters',
            prefixIcon: Icons.lock_outline_rounded,
            textInputAction: TextInputAction.next,
            obscureText: _hidePassword,
            suffixIcon: IconButton(
              tooltip: _hidePassword ? 'Show password' : 'Hide password',
              onPressed: () => setState(() => _hidePassword = !_hidePassword),
              icon: Icon(
                _hidePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) return 'Choose a password.';
              if (value.length < 8) return 'Use at least 8 characters.';
              return null;
            },
          ),
          const SizedBox(height: 15),
          AuthTextField(
            controller: _confirm,
            label: 'Confirm password',
            hint: 'Enter your password again',
            prefixIcon: Icons.lock_outline_rounded,
            textInputAction: TextInputAction.done,
            obscureText: _hideConfirm,
            onSubmitted: (_) => _submit(),
            suffixIcon: IconButton(
              tooltip: _hideConfirm ? 'Show password' : 'Hide password',
              onPressed: () => setState(() => _hideConfirm = !_hideConfirm),
              icon: Icon(
                _hideConfirm
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Confirm your password.';
              }
              if (value != _password.text) return 'Passwords do not match.';
              return null;
            },
          ),
          const SizedBox(height: 22),
          PrimaryAuthButton(
            label: 'Create account',
            isLoading: _loading,
            onPressed: _submit,
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Already have an account? ',
                style: TextStyle(color: AppTheme.muted),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
                ),
                child: const Text('Sign in'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
