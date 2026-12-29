import 'package:firebase_auth/firebase_auth.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../auth_service.dart';
import '../models/account_type.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_components.dart';
import 'welcome_screen.dart';

class AuthCompleteScreen extends StatefulWidget {
  const AuthCompleteScreen({this.accountType, super.key});
  final AccountType? accountType;

  @override
  State<AuthCompleteScreen> createState() => _AuthCompleteScreenState();
}

class _AuthCompleteScreenState extends State<AuthCompleteScreen> {
  final _auth = AuthService();
  bool _loading = false;
  String? _error;

  Future<void> _logout() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _auth.logout();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const WelcomeScreen()),
        (_) => false,
      );
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = authErrorMessage(
            error,
            fallback: 'We could not sign you out. Please try again.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      backgroundColor: AppTheme.page,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      color: AppTheme.paleBlue,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: const Icon(
                      Icons.check_circle_rounded,
                      size: 46,
                      color: AppTheme.blue,
                    ),
                  ),
                  const SizedBox(height: 25),
                  const Text(
                    'You are signed in',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppTheme.navy,
                      fontSize: 29,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    user?.email ?? 'Your FreelanceHub account is ready.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppTheme.muted, fontSize: 15),
                  ),
                  if (widget.accountType != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Selected account type: ${widget.accountType!.label}',
                      style: const TextStyle(
                        color: AppTheme.blue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 30),
                  if (_error != null) ...[
                    AuthNotice(message: _error!),
                    const SizedBox(height: 15),
                  ],
                  PrimaryAuthButton(
                    label: 'Sign out',
                    isLoading: _loading,
                    onPressed: _logout,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
